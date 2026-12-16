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
        "cpu_model":"","cpu_cores":0,"cpu_percent":0,"memory_percent":0,"memory_text":"","network_text":"","ups_status":"Unknown","ups_detail":"","advisories":[]
    }));
    if !configured {
        return Value::Object(out);
    }
    let client = match TrueNasClient::new(
        &settings.server_address,
        &settings.owner_username,
        &settings.api_key,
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
        "core.get_jobs",
    ];
    let responses = match client.call_many(&methods).await {
        Ok(responses) => responses,
        Err(_) => return Value::Object(out),
    };
    let system = responses.first().cloned().unwrap_or(Value::Null);
    let hostname = text(&system, &["hostname"]);
    let version = text(&system, &["version"]);
    let uptime = system
        .get("uptime_seconds")
        .and_then(Value::as_i64)
        .unwrap_or(0);
    out.insert(
        "status".into(),
        json!({
            "configured": true,
            "connected": true,
            "hostname": hostname,
            "truenas_version": version,
            "prune_version": env!("CARGO_PKG_VERSION"),
            "server_address": settings.server_address,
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
            "layout": text(&pool, &["topology", "layout"]),
            "last_scrub": text(&pool, &["last_scrub", "scan"]),
            "encrypted": boolean(&pool, &["encrypted"]),
            "errors": integer(&pool, &["errors"]),
        })
    }).collect::<Vec<_>>();
    let disks = array(responses.get(2).unwrap_or(&Value::Null))
        .into_iter()
        .map(|disk| {
            json!({
                "name": text(&disk, &["name", "devname"]),
                "serial": text(&disk, &["serial"]),
                "pool": text(&disk, &["pool"]),
                "status": text(&disk, &["status"]).to_lowercase().replace(' ', "-"),
                "size": integer(&disk, &["size"]),
                "temperature": integer(&disk, &["temperature"]),
                "smart_status": text(&disk, &["smart_status", "smart"]).to_lowercase(),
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
                "time_machine": boolean(&share, &["timemachine", "time_machine"]),
                "quota": "",
                "users": [],
            })
        })
        .collect::<Vec<_>>();
    let apps = array(responses.get(4).unwrap_or(&Value::Null))
        .into_iter()
        .map(|app| {
            json!({
                "id": text(&app, &["id", "name"]),
                "name": text(&app, &["name", "id"]),
                "category": text(&app, &["category"]),
                "version": text(&app, &["version", "human_version"]),
                "status": text(&app, &["state", "status"]).to_lowercase(),
                "update_available": boolean(&app, &["update_available", "upgrade_available"]),
                "web_url": text(&app, &["web_url", "portal"]),
                "description": text(&app, &["description"]),
            })
        })
        .collect::<Vec<_>>();
    let vms = array(responses.get(5).unwrap_or(&Value::Null))
        .into_iter()
        .map(|vm| {
            json!({
                "id": integer(&vm, &["id"]).to_string(),
                "name": text(&vm, &["name"]),
                "status": text(&vm, &["status", "state"]).to_lowercase(),
                "cpus": integer(&vm, &["vcpus", "cpus"]),
                "memory_mb": integer(&vm, &["memory"]),
                "disk_gb": 0,
                "autostart": boolean(&vm, &["autostart"]),
                "os": text(&vm, &["os_type", "os"]),
            })
        })
        .collect::<Vec<_>>();
    let snapshots = array(responses.get(6).unwrap_or(&Value::Null))
        .into_iter()
        .take(100)
        .map(|snapshot| {
            json!({
                "id": text(&snapshot, &["id"]),
                "name": text(&snapshot, &["snapshot_name", "name"]),
                "dataset": text(&snapshot, &["dataset"]),
                "created": text(&snapshot, &["created"]),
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
                "last_run": text(&job, &["last_run"]),
                "next_run": text(&job, &["next_run"]),
                "status": text(&job, &["state", "status"]).to_lowercase(),
            })
        })
        .collect::<Vec<_>>();
    let mut activity = array(responses.get(10).unwrap_or(&Value::Null))
        .into_iter()
        .take(50)
        .map(job_activity)
        .collect::<Vec<_>>();
    activity.extend(
        array(responses.get(8).unwrap_or(&Value::Null))
            .into_iter()
            .take(50)
            .map(alert_activity),
    );
    let memory_total = integer(&system, &["physmem"]).max(0);
    let cores = integer(&system, &["cores"]);
    out.insert("pools".into(), json!(pools));
    out.insert("disks".into(), json!(disks));
    out.insert("shares".into(), json!(shares));
    out.insert("apps".into(), json!(apps));
    out.insert("vms".into(), json!(vms));
    out.insert("snapshots".into(), json!(snapshots));
    out.insert("replications".into(), json!(replications));
    out.insert("activity".into(), json!(activity));
    out.insert("resources".into(), json!({
        "cpu": {"label":"CPU","value":0,"maximum":100,"display_value":"0%","detail":format!("{} cores", cores)},
        "memory": {"label":"Memory","value":0,"maximum":memory_total,"display_value":"","detail":""}
    }));
    out.insert(
        "health".into(),
        json!({
            "cpu_model": text(&system, &["model"]),
            "cpu_cores": cores,
            "cpu_percent": 0,
            "memory_percent": 0,
            "memory_text": "",
            "network_text": "",
            "ups_status": "Configured",
            "ups_detail": responses.get(9).unwrap_or(&Value::Null).to_string(),
            "advisories": [],
            "uptime_seconds": uptime,
        }),
    );
    Value::Object(out)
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
        "created": text(&job, &["time_started"]),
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
        "created": text(&alert, &["datetime", "created"]),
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
    fn replication_sources_join_arrays() {
        let job = json!({"source_datasets":["tank/media","tank/photos"]});
        assert_eq!(
            string_or_list(&job, "source_datasets"),
            "tank/media, tank/photos"
        );
    }
}
