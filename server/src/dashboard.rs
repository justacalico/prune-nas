use serde_json::{json, Map, Value};

use crate::state::AppState;
use crate::truenas::{array, boolean, integer, text, TrueNasClient};

pub async fn dashboard(state: &AppState) -> Value {
    let settings = state.settings.read().await.clone();
    let mut out = Map::new();
    let configured = settings.configured();
    out.insert(
        "status".into(),
        json!({
            "configured": configured,
            "connected": false,
            "hostname": "",
            "truenas_version": "",
            "prune_version": env!("CARGO_PKG_VERSION"),
            "server_address": settings.server_address,
            "certificate_fingerprint": settings.certificate_fingerprint,
        }),
    );
    for key in [
        "pools",
        "disks",
        "shares",
        "apps",
        "vms",
        "snapshots",
        "replications",
        "activity",
    ] {
        out.insert(key.into(), json!([]));
    }
    out.insert(
        "resources".into(),
        json!({
            "cpu": {"label":"CPU","value":0,"maximum":100,"display_value":"0%","detail":""},
            "memory": {"label":"Memory","value":0,"maximum":0,"display_value":"","detail":""}
        }),
    );
    out.insert("health".into(), json!({
        "cpu_model":"","cpu_cores":0,"cpu_percent":0,"memory_percent":0,"memory_text":"","network_text":"","ups_status":"not_configured","ups_detail":"","advisories":[]
    }));
    if !configured {
        return Value::Object(out);
    }
    let client = match TrueNasClient::new(
        &settings.server_address,
        settings.truenas_username(),
        &settings.api_key,
        &settings.certificate_fingerprint,
    ) {
        Ok(client) => client,
        Err(_) => return Value::Object(out),
    };
    let methods = [
        "system.info",
        "pool.query",
        "disk.query",
        "sharing.smb.query",
        "app.query",
        "vm.query",
        "pool.snapshot.query",
        "replication.query",
        "alert.list",
        "ups.config",
        "disk.temperatures",
        "core.get_jobs",
        "pool.dataset.query",
    ];
    let (responses, realtime) = tokio::join!(client.call_many(&methods), client.realtime());
    let responses = match responses {
        Ok(responses) => responses,
        Err(_) => return Value::Object(out),
    };
    let realtime = realtime.unwrap_or(Value::Null);
    let system = responses.first().cloned().unwrap_or(Value::Null);
    let hostname = text(&system, &["hostname"]);
    let version = text(&system, &["version"]);
    let uptime = system
        .get("uptime_seconds")
        .and_then(Value::as_f64)
        .unwrap_or(0.0) as i64;
    out.insert(
        "status".into(),
        json!({
            "configured": true,
            "connected": true,
            "hostname": hostname,
            "truenas_version": version,
            "prune_version": env!("CARGO_PKG_VERSION"),
            "server_address": settings.server_address,
            "certificate_fingerprint": settings.certificate_fingerprint,
        }),
    );
    let pools = array(responses.get(1).unwrap_or(&Value::Null)).into_iter().map(|pool| {
        let size = integer(&pool, &["size", "capacity"]);
        let allocated = integer(&pool, &["allocated", "used"]);
        let free = integer(&pool, &["free"]).max(size.saturating_sub(allocated));
        let healthy = boolean(&pool, &["healthy"]);
        json!({
            "name": text(&pool, &["name"]),
            "status": if healthy { "online".to_string() } else { text(&pool, &["status"]).to_lowercase() },
            "size": size,
            "used": allocated,
            "free": free,
            "layout": pool_layout(&pool),
            "last_scrub": scan_text(&pool),
            "encrypted": boolean(&pool, &["encrypted"]),
            "errors": 0,
        })
    }).collect::<Vec<_>>();
    let temperatures = responses.get(10).cloned().unwrap_or(Value::Null);
    let disks = array(responses.get(2).unwrap_or(&Value::Null))
        .into_iter()
        .map(|disk| {
            let name = text(&disk, &["name", "devname"]);
            let status = text(&disk, &["status"]).to_lowercase().replace(' ', "-");
            json!({
                "name": name,
                "serial": text(&disk, &["serial"]),
                "pool": text(&disk, &["pool"]),
                "status": if status.is_empty() { "unknown" } else { &status },
                "size": integer(&disk, &["size"]),
                "temperature": temperatures
                    .get(&name)
                    .and_then(Value::as_f64)
                    .map(|temperature| temperature as i64),
                "smart_status": "unknown",
            })
        })
        .collect::<Vec<_>>();
    let shares = array(responses.get(3).unwrap_or(&Value::Null))
        .into_iter()
        .map(|share| {
            json!({
                "name": text(&share, &["name"]),
                "path": text(&share, &["path"]),
                "type": "SMB",
                "public": boolean(&share, &["guestok"]),
                "time_machine": text(&share, &["purpose"]) == "TIMEMACHINE_SHARE",
                "quota": "",
                "users": [],
            })
        })
        .collect::<Vec<_>>();
    let apps = array(responses.get(4).unwrap_or(&Value::Null))
        .into_iter()
        .map(|app| {
            let metadata = app.get("metadata").cloned().unwrap_or(Value::Null);
            json!({
                "id": text(&app, &["id", "name"]),
                "name": text(&app, &["name", "id"]),
                "category": first_text(&metadata, "categories"),
                "version": text(&app, &["human_version", "version"]),
                "status": text(&app, &["state", "status"]).to_lowercase(),
                "update_available": boolean(&app, &["update_available", "upgrade_available"]),
                "web_url": app_portal(&app, &settings.server_address),
                "description": text(&metadata, &["description"]),
                "icon_url": app_icon(&app),
            })
        })
        .collect::<Vec<_>>();
    let datasets = array(responses.get(12).unwrap_or(&Value::Null));
    let vms = array(responses.get(5).unwrap_or(&Value::Null))
        .into_iter()
        .map(|vm| {
            json!({
                "id": integer(&vm, &["id"]).to_string(),
                "name": text(&vm, &["name"]),
                "status": text_path(&vm, &["status", "state"]).to_lowercase(),
                "cpus": integer(&vm, &["vcpus", "cpus"]),
                "memory_mb": integer(&vm, &["memory"]),
                "disk_gb": vm_disk_gb(&vm, &datasets),
                "autostart": boolean(&vm, &["autostart"]),
                "os": text(&vm, &["os_type", "os"]),
            })
        })
        .collect::<Vec<_>>();
    let snapshots = array(responses.get(6).unwrap_or(&Value::Null))
        .into_iter()
        .take(100)
        .map(|snapshot| {
            let id = text(&snapshot, &["id"]);
            let (dataset, name) = id
                .split_once('@')
                .map(|(dataset, name)| (dataset.to_string(), name.to_string()))
                .unwrap_or((String::new(), id.clone()));
            json!({
                "id": id,
                "name": name,
                "dataset": dataset,
                "created": text_path(&snapshot, &["properties", "creation", "value"]),
                "recursive": false,
                "retention": "",
            })
        })
        .collect::<Vec<_>>();
    let replications = array(responses.get(7).unwrap_or(&Value::Null))
        .into_iter()
        .map(|job| {
            json!({
                "id": integer(&job, &["id"]),
                "name": text(&job, &["name"]),
                "source": string_or_list(&job, "source_datasets"),
                "target": text(&job, &["target_dataset"]),
                "direction": text(&job, &["direction"]).to_lowercase(),
                "transport": text(&job, &["transport"]).to_lowercase(),
                "last_run": timestamp_text(job.get("state").and_then(|state| state.get("datetime")).unwrap_or(&Value::Null)),
                "next_run": "",
                "status": text_path(&job, &["state", "state"]).to_lowercase(),
            })
        })
        .collect::<Vec<_>>();
    let mut activity = array(responses.get(11).unwrap_or(&Value::Null))
        .into_iter()
        .take(50)
        .map(job_activity)
        .collect::<Vec<_>>();
    let alerts = array(responses.get(8).unwrap_or(&Value::Null));
    let advisories = alert_advisories(&alerts);
    activity.extend(alerts.into_iter().take(50).map(alert_activity));
    let cores = integer(&system, &["cores"]);
    let cpu_percent = number_path(&realtime, &["cpu", "cpu", "usage"]);
    let memory_total = integer_path(&realtime, &["memory", "physical_memory_total"])
        .max(integer(&system, &["physmem"]).max(0));
    let memory_available = integer_path(&realtime, &["memory", "physical_memory_available"]);
    let memory_used = if memory_available > 0 {
        memory_total.saturating_sub(memory_available)
    } else {
        0
    };
    let memory_percent = if memory_total > 0 {
        memory_used as f64 * 100.0 / memory_total as f64
    } else {
        0.0
    };
    let network_rate = realtime
        .get("interfaces")
        .and_then(Value::as_object)
        .map(|interfaces| {
            interfaces
                .values()
                .map(|interface| {
                    number_path(interface, &["received_bytes_rate"])
                        + number_path(interface, &["sent_bytes_rate"])
                })
                .sum::<f64>()
        })
        .unwrap_or(0.0);
    out.insert("pools".into(), json!(pools));
    out.insert("disks".into(), json!(disks));
    out.insert("shares".into(), json!(shares));
    out.insert("apps".into(), json!(apps));
    out.insert("vms".into(), json!(vms));
    out.insert("snapshots".into(), json!(snapshots));
    out.insert("replications".into(), json!(replications));
    out.insert("activity".into(), json!(activity));
    out.insert("resources".into(), json!({
        "cpu": {"label":"CPU","value":cpu_percent,"maximum":100,"display_value":format!("{cpu_percent:.0}%"),"detail":format!("{} cores", cores)},
        "memory": {"label":"Memory","value":memory_used,"maximum":memory_total,"display_value":format!("{} / {}", format_bytes(memory_used), format_bytes(memory_total)),"detail":""}
    }));
    let ups = responses.get(9).unwrap_or(&Value::Null);
    let ups_configured = (!text(ups, &["driver"]).is_empty() && !text(ups, &["port"]).is_empty())
        || (text(ups, &["mode"]) == "SLAVE" && !text(ups, &["remotehost"]).is_empty());
    out.insert(
        "health".into(),
        json!({
            "cpu_model": text(&system, &["model"]),
            "cpu_cores": cores,
            "cpu_percent": cpu_percent,
            "memory_percent": memory_percent,
            "memory_text": format!("{} / {}", format_bytes(memory_used), format_bytes(memory_total)),
            "network_text": format!("{}/s network throughput", format_bytes(network_rate as i64)),
            "uptime_seconds": uptime,
            "ups_status": if ups_configured { "configured" } else { "not_configured" },
            "ups_detail": if ups_configured {
                [text(ups, &["mode"]), text(ups, &["complete_identifier"])]
                    .into_iter()
                    .filter(|part| !part.is_empty())
                    .collect::<Vec<_>>()
                    .join(" · ")
            } else {
                String::new()
            },
            "advisories": advisories,
        }),
    );
    Value::Object(out)
}

fn text_path(value: &Value, path: &[&str]) -> String {
    let mut current = value;
    for key in path {
        let Some(next) = current.get(*key) else {
            return String::new();
        };
        current = next;
    }
    current.as_str().unwrap_or_default().to_string()
}

fn alert_advisories(alerts: &[Value]) -> Vec<String> {
    alerts
        .iter()
        .filter(|alert| !boolean(alert, &["dismissed"]))
        .filter_map(|alert| {
            let detail = text(alert, &["formatted", "message"]);
            let title = text(alert, &["klass", "title"]);
            let advisory = if detail.is_empty() { title } else { detail };
            if advisory.is_empty() {
                None
            } else {
                Some(advisory)
            }
        })
        .take(10)
        .collect()
}

fn first_text(value: &Value, key: &str) -> String {
    value
        .get(key)
        .and_then(Value::as_array)
        .and_then(|values| values.first())
        .and_then(Value::as_str)
        .unwrap_or_default()
        .to_string()
}

fn app_icon(app: &Value) -> String {
    let metadata = app.get("metadata").unwrap_or(&Value::Null);
    let raw = {
        let from_metadata = text(metadata, &["icon", "icon_url"]);
        if from_metadata.is_empty() {
            text(app, &["icon", "icon_url"])
        } else {
            from_metadata
        }
    };
    if raw.starts_with("https://") || raw.starts_with("http://") {
        raw
    } else {
        String::new()
    }
}

fn app_portal(app: &Value, server_address: &str) -> String {
    let Some(portals) = app.get("portals").and_then(Value::as_object) else {
        return String::new();
    };
    let portal_value = portals.get("Web UI").or_else(|| portals.values().next());
    let Some(portal) = portal_value.and_then(|value| {
        value
            .as_str()
            .map(str::to_string)
            .or_else(|| value.get("url").and_then(Value::as_str).map(str::to_string))
    }) else {
        return String::new();
    };
    let host = server_address
        .trim_end_matches('/')
        .split("://")
        .last()
        .unwrap_or_default()
        .split('/')
        .next()
        .unwrap_or_default()
        .split(':')
        .next()
        .unwrap_or_default();
    if host.is_empty() {
        portal
    } else {
        portal.replace("0.0.0.0", host).replace("[::]", host)
    }
}

fn vm_disk_gb(vm: &Value, datasets: &[Value]) -> i64 {
    let bytes = array(vm.get("devices").unwrap_or(&Value::Null))
        .iter()
        .filter(|device| {
            text(device, &["dtype"]) == "DISK"
                || text_path(device, &["attributes", "dtype"]) == "DISK"
        })
        .filter_map(|device| {
            let path = text_path(device, &["attributes", "path"]);
            let dataset = path.strip_prefix("/dev/zvol/").unwrap_or(&path);
            datasets
                .iter()
                .find(|dataset_value| text(dataset_value, &["id"]) == dataset)
                .map(|dataset_value| integer_path(dataset_value, &["volsize", "parsed"]))
        })
        .sum::<i64>();
    bytes / 1024_i64.pow(3)
}

fn pool_layout(pool: &Value) -> String {
    let Some(vdevs) = pool
        .get("topology")
        .and_then(|topology| topology.get("data"))
        .and_then(Value::as_array)
    else {
        return String::new();
    };
    let types = vdevs
        .iter()
        .filter_map(|vdev| vdev.get("type").and_then(Value::as_str))
        .map(|kind| {
            if kind == "DISK" {
                "stripe".into()
            } else {
                kind.to_lowercase()
            }
        })
        .collect::<Vec<_>>();
    if types.is_empty() {
        String::new()
    } else if types.iter().all(|kind| kind == &types[0]) && types.len() > 1 {
        format!("{} x{}", types[0], types.len())
    } else {
        types.join(", ")
    }
}

fn scan_text(pool: &Value) -> String {
    let scan = pool.get("scan").cloned().unwrap_or(Value::Null);
    let state = text(&scan, &["state"]);
    if !state.is_empty() {
        return state.to_lowercase();
    }
    "never".into()
}

fn timestamp_text(value: &Value) -> String {
    if let Some(milliseconds) = value.get("$date").and_then(Value::as_i64) {
        return chrono::DateTime::from_timestamp_millis(milliseconds)
            .map(|date| date.format("%Y-%m-%d %H:%M UTC").to_string())
            .unwrap_or_default();
    }
    text(value, &["$date"])
}

fn number_path(value: &Value, path: &[&str]) -> f64 {
    let mut current = value;
    for key in path {
        let Some(next) = current.get(*key) else {
            return 0.0;
        };
        current = next;
    }
    current.as_f64().unwrap_or(0.0)
}

fn integer_path(value: &Value, path: &[&str]) -> i64 {
    let mut current = value;
    for key in path {
        let Some(next) = current.get(*key) else {
            return 0;
        };
        current = next;
    }
    current
        .as_i64()
        .or_else(|| current.as_u64().map(|value| value as i64))
        .unwrap_or(0)
}

fn format_bytes(value: i64) -> String {
    if value <= 0 {
        return "0 B".into();
    }
    let units = ["B", "KiB", "MiB", "GiB", "TiB"];
    let mut size = value as f64;
    let mut unit = 0;
    while size >= 1024.0 && unit < units.len() - 1 {
        size /= 1024.0;
        unit += 1;
    }
    if unit == 0 {
        format!("{value} B")
    } else {
        format!("{size:.1} {}", units[unit])
    }
}

fn string_or_list(value: &Value, key: &str) -> String {
    value
        .get(key)
        .and_then(Value::as_array)
        .map(|items| {
            items
                .iter()
                .filter_map(Value::as_str)
                .collect::<Vec<_>>()
                .join(", ")
        })
        .filter(|joined| !joined.is_empty())
        .unwrap_or_else(|| text(value, &[key]))
}

fn job_activity(job: Value) -> Value {
    let state = text(&job, &["state"]);
    let progress = job.get("progress").cloned().unwrap_or(Value::Null);
    let percent = progress.get("percent").and_then(Value::as_i64).unwrap_or(0);
    let description = text(&progress, &["description"]);
    let error = text(&job, &["error", "exception"]);
    let running = matches!(state.as_str(), "WAITING" | "RUNNING");
    json!({
        "id": format!("job-{}", integer(&job, &["id"])),
        "title": text(&job, &["description", "method"]),
        "detail": if error.is_empty() { description } else { error },
        "level": if state == "FAILED" { "critical" } else { "info" },
        "progress": percent.clamp(0, 100),
        "running": running,
        "dismissed": true,
        "created": timestamp_text(job.get("time_started").unwrap_or(&Value::Null)),
    })
}

fn alert_activity(alert: Value) -> Value {
    json!({
        "id": text(&alert, &["uuid", "id"]),
        "title": text(&alert, &["klass", "title"]),
        "detail": text(&alert, &["formatted", "message"]),
        "level": text(&alert, &["level"]).to_lowercase(),
        "progress": 0,
        "running": false,
        "dismissed": boolean(&alert, &["dismissed"]),
        "created": timestamp_text(alert.get("datetime").unwrap_or(&Value::Null)),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn jobs_become_running_activity() {
        let item = job_activity(json!({
            "id": 12,
            "method": "app.upgrade",
            "description": "Upgrading app",
            "state": "RUNNING",
            "progress": {"percent": 42, "description": "Pulling image"},
            "time_started": "2026-12-16T18:00:00Z"
        }));
        assert_eq!(item["id"], "job-12");
        assert_eq!(item["progress"], 42);
        assert_eq!(item["running"], true);
        assert_eq!(item["detail"], "Pulling image");
    }

    #[test]
    fn failed_jobs_keep_the_error_visible() {
        let item = job_activity(json!({
            "id": 13,
            "method": "replication.run",
            "state": "FAILED",
            "error": "target dataset is missing",
            "progress": {"percent": null, "description": null}
        }));
        assert_eq!(item["level"], "critical");
        assert_eq!(item["detail"], "target dataset is missing");
        assert_eq!(item["running"], false);
    }

    #[test]
    fn truenas_25_10_nested_values_are_mapped() {
        let snapshot_id = "tank/media@baseline";
        let (dataset, name) = snapshot_id.split_once('@').unwrap();
        assert_eq!(dataset, "tank/media");
        assert_eq!(name, "baseline");
        let pool = json!({"topology":{"data":[{"type":"RAIDZ1"},{"type":"RAIDZ1"}]},"scan":{"state":null}});
        assert_eq!(pool_layout(&pool), "raidz1 x2");
        let stripe = json!({"topology":{"data":[{"type":"DISK"}]}});
        assert_eq!(pool_layout(&stripe), "stripe");
        assert_eq!(scan_text(&pool), "never");
        let vm = json!({"status":{"state":"STOPPED"}});
        assert_eq!(text_path(&vm, &["status", "state"]), "STOPPED");
        assert_eq!(
            timestamp_text(&json!({"$date": 1797447468000_i64})),
            "2026-12-16 18:57 UTC"
        );
    }

    #[test]
    fn active_alerts_become_health_advisories() {
        let alerts = [
            json!({"formatted":"disk warning","dismissed":false}),
            json!({"klass":"PoolDegraded","dismissed":false}),
            json!({"formatted":"old warning","dismissed":true}),
        ];
        assert_eq!(alert_advisories(&alerts), ["disk warning", "PoolDegraded"]);
    }

    #[test]
    fn app_metadata_portals_and_vm_disks_are_mapped() {
        let app = json!({
            "metadata":{"categories":["sync"],"description":"File sync"},
            "portals":{"Admin":"http://0.0.0.0:3000/","Web UI":"http://0.0.0.0:20910/"}
        });
        assert_eq!(first_text(&app["metadata"], "categories"), "sync");
        assert_eq!(app_icon(&app), "");
        let with_icon = json!({
            "metadata":{"icon":"https://media.sys.truenas.net/apps/radarr/icons/icon.png"},
        });
        assert_eq!(
            app_icon(&with_icon),
            "https://media.sys.truenas.net/apps/radarr/icons/icon.png"
        );
        let top_level = json!({"icon_url":"http://nas.example/icon.svg"});
        assert_eq!(app_icon(&top_level), "http://nas.example/icon.svg");
        let relative = json!({"metadata":{"icon":"icons/icon.png"}});
        assert_eq!(app_icon(&relative), "");
        assert_eq!(
            app_portal(&app, "https://nas.example"),
            "http://nas.example:20910/"
        );
        let vm =
            json!({"devices":[{"attributes":{"dtype":"DISK","path":"/dev/zvol/tank/vm-disk0"}}]});
        let datasets = [json!({"id":"tank/vm-disk0","volsize":{"parsed":2147483648_i64}})];
        assert_eq!(vm_disk_gb(&vm, &datasets), 2);
    }

    #[test]
    fn realtime_metrics_are_read_from_nested_fields() {
        let metrics = json!({
            "cpu": {"cpu": {"usage": 12.5}},
            "memory": {"physical_memory_total": 8192, "physical_memory_available": 2048},
            "interfaces": {"eth0": {"received_bytes_rate": 1024.0, "sent_bytes_rate": 1024.0}}
        });
        assert_eq!(number_path(&metrics, &["cpu", "cpu", "usage"]), 12.5);
        assert_eq!(
            integer_path(&metrics, &["memory", "physical_memory_total"]),
            8192
        );
        assert_eq!(format_bytes(6144), "6.0 KiB");
    }

    #[test]
    fn replication_sources_join_arrays() {
        let job = json!({"source_datasets":["tank/media","tank/photos"]});
        assert_eq!(
            string_or_list(&job, "source_datasets"),
            "tank/media, tank/photos"
        );
    }
}
