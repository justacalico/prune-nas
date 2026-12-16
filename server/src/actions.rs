use serde_json::{json, Value};

use crate::state::AppState;
use crate::truenas::TrueNasClient;

pub async fn run_action(
    state: &AppState,
    target: &str,
    action: &str,
    values: Value,
) -> (bool, String) {
    if target == "system" && action == "check-os-update" {
        return call(state, "update.status", json!([])).await;
    }
    if let Some(name) = target.strip_prefix("app:") {
        let method = match action {
            "start" => "app.start",
            "stop" => "app.stop",
            "restart" => "app.redeploy",
            "update" => "app.upgrade",
            "delete" => "app.delete",
            _ => "",
        };
        if !method.is_empty() {
            let params = match action {
                "start" | "stop" | "restart" => json!([name]),
                "update" => json!([name, {"app_version":"latest","snapshot_hostpaths":true}]),
                "delete" => {
                    json!([name, {"remove_images":true,"remove_ix_volumes":false,"force_remove_ix_volumes":false,"force_remove_custom_app":false}])
                }
                _ => json!([name]),
            };
            return call(state, method, params).await;
        }
    }
    if let Some(id) = target.strip_prefix("vm:") {
        let method = match action {
            "start" => "vm.start",
            "stop" => "vm.stop",
            "restart" => "vm.restart",
            "pause" => "vm.suspend",
            "resume" => "vm.resume",
            "clone" => "vm.clone",
            "delete" => "vm.delete",
            _ => "",
        };
        if !method.is_empty() {
            let id_value = match id.parse::<i64>() {
                Ok(id_value) => id_value,
                Err(_) => return (false, "invalid VM id".into()),
            };
            let params = match action {
                "start" => json!([id_value, {"overcommit":false}]),
                "stop" => json!([id_value, {"force":false,"force_after_timeout":false}]),
                "delete" => json!([id_value, {"zvols":true,"force":false}]),
                _ => json!([id_value]),
            };
            return call(state, method, params).await;
        }
    }
    if let Some(name) = target.strip_prefix("snapshot:") {
        if action == "delete" {
            return call(
                state,
                "pool.snapshot.delete",
                json!([name, {"recursive":false,"defer":false}]),
            )
            .await;
        }
        if action == "rollback" {
            return call(
                state,
                "pool.snapshot.rollback",
                json!([name, {"recursive":false,"recursive_clones":false,"force":false,"recursive_rollback":false}]),
            )
            .await;
        }
    }
    if target == "snapshots" && action == "create" {
        let dataset = values
            .get("dataset")
            .and_then(Value::as_str)
            .unwrap_or_default();
        if dataset.is_empty() {
            return (false, "choose a dataset".into());
        }
        let name = values
            .get("name")
            .and_then(Value::as_str)
            .unwrap_or("manual");
        return call(
            state,
            "pool.snapshot.create",
            json!([{"dataset": dataset, "name": name, "recursive": false}]),
        )
        .await;
    }
    if let Some(name) = target.strip_prefix("pool:") {
        if action == "scrub" {
            return call(state, "pool.scrub.scrub", json!([name, "START"])).await;
        }
    }
    if let Some(name) = target.strip_prefix("replication:") {
        if action == "run" {
            let id = match name.parse::<i64>() {
                Ok(id) => id,
                Err(_) => return (false, "invalid replication id".into()),
            };
            return call(state, "replication.run", json!([id])).await;
        }
    }
    if action == "dismiss" && target.starts_with("activity:") {
        let id = target.strip_prefix("activity:").unwrap_or_default();
        if id.is_empty() || id.starts_with("job-") {
            return (false, "invalid alert id".into());
        }
        return call(state, "alert.dismiss", json!([id])).await;
    }
    if target == "replications" && action == "create" {
        let name = text_value(&values, "name");
        let source = text_value(&values, "source");
        let target_dataset = text_value(&values, "target");
        let transport = text_value(&values, "transport");
        let transport = if transport.is_empty() {
            "LOCAL".into()
        } else {
            transport.to_uppercase().replace(' ', "")
        };
        if transport != "LOCAL" {
            return (
                false,
                "remote replication needs SSH credential setup, which is not available yet".into(),
            );
        }
        return call(
            state,
            "replication.create",
            json!([{
                "name": name,
                "direction": "PUSH",
                "transport": transport,
                "source_datasets": [source],
                "target_dataset": target_dataset,
                "recursive": true,
                "retention_policy": "SOURCE",
                "auto": false,
                "name_regex": ".*",
                "enabled": true
            }]),
        )
        .await;
    }
    if target == "folders" && action == "create-user" {
        let username = text_value(&values, "username");
        let password = text_value(&values, "password");
        return call(
            state,
            "user.create",
            json!([{
                "username": username,
                "full_name": username,
                "password": password,
                "smb": true,
                "group_create": true,
                "home": "/var/empty",
                "shell": "/usr/sbin/nologin"
            }]),
        )
        .await;
    }
    if target == "folders" && action == "create-folder" {
        let pool = text_value(&values, "pool");
        let name = text_value(&values, "name");
        let dataset = format!("{pool}/{name}");
        let quota = match parse_quota(&text_value(&values, "quota")) {
            Ok(quota) => quota,
            Err(error) => return (false, error),
        };
        let mut dataset_options = serde_json::Map::new();
        dataset_options.insert("name".into(), json!(dataset));
        dataset_options.insert("comments".into(), json!("Created by Prune"));
        if let Some(quota) = quota {
            dataset_options.insert("quota".into(), json!(quota));
        }
        let created = call(
            state,
            "pool.dataset.create",
            json!([Value::Object(dataset_options)]),
        )
        .await;
        if !created.0 {
            return created;
        }
        return call(
            state,
            "sharing.smb.create",
            json!([{
                "name": name,
                "path": format!("/mnt/{pool}/{name}"),
                "purpose": "DEFAULT_SHARE",
                "enabled": true
            }]),
        )
        .await;
    }
    if target == "storage" && action == "create-pool" {
        let name = text_value(&values, "name");
        if name.is_empty() {
            return (false, "enter a pool name".into());
        }
        let layout = text_value(&values, "layout").to_uppercase();
        let minimum = match layout.as_str() {
            "STRIPE" => 1,
            "MIRROR" => 2,
            "RAIDZ1" => 2,
            "RAIDZ2" => 3,
            "RAIDZ3" => 4,
            _ => {
                return (
                    false,
                    "use a stripe, mirror, raidz1, raidz2 or raidz3 layout".into(),
                )
            }
        };
        let mut disks = Vec::new();
        for disk in text_value(&values, "disks")
            .split(|character: char| character == ',' || character.is_whitespace())
            .map(str::trim)
            .filter(|disk| !disk.is_empty())
        {
            let disk = disk.strip_prefix("/dev/").unwrap_or(disk).to_string();
            if disks.contains(&disk) {
                return (false, format!("disk {disk} is listed twice"));
            }
            disks.push(disk);
        }
        if disks.len() < minimum {
            return (false, format!("{layout} needs at least {minimum} disks"));
        }
        return call(
            state,
            "pool.create",
            json!([{
                "name": name,
                "encryption": false,
                "allow_duplicate_serials": text_value(&values, "allow_duplicate_serials") == "true",
                "topology": {
                    "data": [{"type": layout, "disks": disks}]
                }
            }]),
        )
        .await;
    }
    if target == "vms" && action == "create" {
        let name = text_value(&values, "name");
        if name.is_empty()
            || !name
                .chars()
                .all(|character| character.is_ascii_alphanumeric())
        {
            return (
                false,
                "VM names can only contain letters and numbers".into(),
            );
        }
        let memory = match parse_memory_mb(&text_value(&values, "memory")) {
            Ok(memory) => memory,
            Err(error) => return (false, error),
        };
        let cpus = match text_value(&values, "cpus").parse::<i64>() {
            Ok(cpus) if cpus > 0 => cpus,
            _ => return (false, "enter a positive CPU count".into()),
        };
        let pool = text_value(&values, "pool");
        if pool.is_empty() {
            return (false, "choose a storage pool".into());
        }
        let disk_size = match parse_disk_size(&text_value(&values, "disk")) {
            Ok(size) => size,
            Err(error) => return (false, error),
        };
        let os = text_value(&values, "os");
        let interfaces = match call_value(state, "interface.query", json!([])).await {
            Ok(interfaces) => interfaces,
            Err(error) => return (false, error),
        };
        let nic_choices = match call_value(state, "vm.device.nic_attach_choices", json!([])).await {
            Ok(choices) => choices,
            Err(error) => return (false, error),
        };
        let Some(nic_attach) = choose_nic_attach(&nic_choices, &interfaces) else {
            return (false, "no host network interface is available".into());
        };
        let created = call_value(
            state,
            "vm.create",
            json!([{
                "name": name,
                "description": if os.is_empty() { "Created by Prune".into() } else { format!("Created by Prune for {os}") },
                "memory": memory,
                "vcpus": cpus,
                "cores": cpus,
                "threads": 1,
                "autostart": false,
                "ensure_display_device": false,
                "bootloader": "UEFI",
                "time": "LOCAL"
            }]),
        )
        .await;
        let created = match created {
            Ok(created) => created,
            Err(error) => return (false, error),
        };
        let id = created.get("id").and_then(Value::as_i64).unwrap_or(0);
        if id == 0 {
            return (false, "TrueNAS did not return the new VM id".into());
        }
        let zvol = format!("{pool}/{name}-disk0");
        let devices = [
            json!({
                "vm": id,
                "order": 1000,
                "attributes": {
                    "dtype": "DISK",
                    "create_zvol": true,
                    "zvol_name": zvol,
                    "zvol_volsize": disk_size,
                    "type": "VIRTIO"
                }
            }),
            json!({
                "vm": id,
                "order": 1001,
                "attributes": {"dtype": "NIC", "type": "VIRTIO", "nic_attach": nic_attach}
            }),
            json!({
                "vm": id,
                "order": 1002,
                "attributes": {
                    "dtype": "DISPLAY",
                    "type": "SPICE",
                    "bind": "127.0.0.1",
                    "web": true,
                    "password": uuid::Uuid::new_v4().simple().to_string()
                }
            }),
        ];
        for device in devices {
            if let Err(error) = call_value(state, "vm.device.create", json!([device])).await {
                let _ =
                    call_value(state, "vm.delete", json!([id, {"zvols":true,"force":true}])).await;
                return (false, error);
            }
        }
        return (true, "VM created".into());
    }
    if target == "files" && action == "mkdir" {
        let path = text_value(&values, "path");
        return call(
            state,
            "filesystem.mkdir",
            json!([{"path": path, "options": {"mode": "755", "raise_chmod_error": true}}]),
        )
        .await;
    }
    if target == "files" && action == "download-url" {
        let url = text_value(&values, "url");
        let path = text_value(&values, "path");
        return crate::files::download_url_to_truenas(state, &url, &path).await;
    }
    if target == "apps" && action == "install" {
        let app = text_value(&values, "app");
        if app.is_empty() {
            return (false, "enter an application name".into());
        }
        let docker = match call_value(state, "docker.config", json!([])).await {
            Ok(docker) => docker,
            Err(error) => return (false, error),
        };
        let configured_pool = text_value(&docker, "pool");
        if configured_pool.is_empty() {
            let pool = text_value(&values, "pool");
            if pool.is_empty() {
                return (false, "choose a pool for application storage".into());
            }
            if let Err(error) = call_job_value(
                state,
                "docker.update",
                json!([{"pool": pool, "enable_image_updates": true}]),
            )
            .await
            {
                return (false, error);
            }
        }
        let mut catalog = None;
        let mut catalog_error = String::new();
        for train in ["stable", "community"] {
            match call_value(
                state,
                "catalog.get_app_details",
                json!([app, {"train": train}]),
            )
            .await
            {
                Ok(details) => {
                    catalog = Some((train, details));
                    break;
                }
                Err(error) => catalog_error = error,
            }
        }
        if catalog.is_none() {
            if let Err(error) = call_job_value(state, "catalog.sync", json!([])).await {
                return (false, error);
            }
            for train in ["stable", "community"] {
                match call_value(
                    state,
                    "catalog.get_app_details",
                    json!([app, {"train": train}]),
                )
                .await
                {
                    Ok(details) => {
                        catalog = Some((train, details));
                        break;
                    }
                    Err(error) => catalog_error = error,
                }
            }
        }
        let Some((train, details)) = catalog else {
            return (false, catalog_error);
        };
        let version = text_value(&details, "latest_version");
        let values = details
            .get("versions")
            .and_then(|versions| versions.get(&version))
            .and_then(|version| version.get("values"))
            .cloned()
            .unwrap_or_else(|| json!({}));
        return call(
            state,
            "app.create",
            json!([{
                "app_name": app,
                "catalog_app": app,
                "train": train,
                "version": version,
                "values": values
            }]),
        )
        .await;
    }
    (
        false,
        "This action is not implemented by the backend yet".into(),
    )
}

fn choose_nic_attach(choices: &Value, interfaces: &Value) -> Option<String> {
    let mut names = choices
        .as_object()?
        .keys()
        .cloned()
        .collect::<Vec<String>>();
    names.sort();
    let interface_list = interfaces.as_array().cloned().unwrap_or_default();
    let interface_up = |name: &str, require_address: bool| {
        interface_list.iter().any(|interface| {
            let state = interface.get("state").cloned().unwrap_or(Value::Null);
            let up = crate::truenas::text(&state, &["link_state"]) == "LINK_STATE_UP";
            let has_address = state
                .get("aliases")
                .and_then(Value::as_array)
                .map(|aliases| {
                    aliases
                        .iter()
                        .any(|alias| crate::truenas::text(alias, &["type"]) == "INET")
                })
                .unwrap_or(false);
            crate::truenas::text(interface, &["name"]) == name
                && up
                && (!require_address || has_address)
        })
    };
    names
        .iter()
        .find(|name| interface_up(name, true))
        .or_else(|| names.iter().find(|name| interface_up(name, false)))
        .or_else(|| names.first())
        .cloned()
}

fn parse_disk_size(input: &str) -> Result<i64, String> {
    let input = input.trim();
    if input.is_empty() {
        return Ok(20 * 1024_i64.pow(3));
    }
    let normalized;
    let input = if input.chars().all(|character| character.is_ascii_digit()) {
        normalized = format!("{input} GiB");
        normalized.as_str()
    } else {
        input
    };
    let size = parse_size(input)?.unwrap_or(20 * 1024_i64.pow(3));
    if size < 1024_i64.pow(3) {
        return Err("VM disks must be at least 1 GiB".into());
    }
    Ok(size)
}

fn parse_memory_mb(input: &str) -> Result<i64, String> {
    let input = input.trim();
    if input.is_empty() {
        return Err("enter memory in MiB, or a size such as 4 GiB".into());
    }
    let memory = if input.chars().all(|character| character.is_ascii_digit()) {
        input
            .parse::<i64>()
            .map_err(|_| "enter memory".to_string())?
    } else {
        parse_size(input)?.ok_or_else(|| "enter memory".to_string())? / 1024_i64.pow(2)
    };
    if memory < 20 {
        return Err("TrueNAS VMs need at least 20 MiB of memory".into());
    }
    Ok(memory)
}

fn parse_quota(input: &str) -> Result<Option<i64>, String> {
    let Some(bytes) = parse_size(input)? else {
        return Ok(None);
    };
    if bytes < 1024 * 1024 * 1024 {
        return Err("TrueNAS quotas must be at least 1 GiB".into());
    }
    Ok(Some(bytes))
}

fn parse_size(input: &str) -> Result<Option<i64>, String> {
    let input = input.trim();
    if input.is_empty() {
        return Ok(None);
    }
    let split = input
        .find(|character: char| character.is_ascii_alphabetic())
        .unwrap_or(input.len());
    let amount = input[..split]
        .trim()
        .parse::<f64>()
        .map_err(|_| "enter a size such as 2 TiB or 500 GiB".to_string())?;
    if amount <= 0.0 {
        return Err("enter a positive size".into());
    }
    let unit = input[split..].trim().to_ascii_lowercase().replace(' ', "");
    let multiplier = match unit.as_str() {
        "" | "b" => 1.0,
        "k" | "kb" | "kib" => 1024.0,
        "m" | "mb" | "mib" => 1024.0_f64.powi(2),
        "g" | "gb" | "gib" => 1024.0_f64.powi(3),
        "t" | "tb" | "tib" => 1024.0_f64.powi(4),
        _ => return Err("enter a size such as 2 TiB or 500 GiB".into()),
    };
    Ok(Some((amount * multiplier) as i64))
}

fn text_value(values: &Value, key: &str) -> String {
    values
        .get(key)
        .and_then(Value::as_str)
        .unwrap_or_default()
        .to_string()
}

async fn call(state: &AppState, method: &str, params: Value) -> (bool, String) {
    let job_method = matches!(
        method,
        "app.start"
            | "app.stop"
            | "app.redeploy"
            | "app.upgrade"
            | "app.delete"
            | "app.create"
            | "vm.stop"
            | "vm.restart"
            | "pool.create"
            | "pool.scrub.scrub"
            | "replication.run"
    );
    match call_value(state, method, params).await {
        Ok(_) if job_method => (true, "Action started".into()),
        Ok(_) => (true, "Action completed".into()),
        Err(error) => (false, error),
    }
}

async fn call_value(state: &AppState, method: &str, params: Value) -> Result<Value, String> {
    let settings = state.settings.read().await.clone();
    let client = TrueNasClient::new(
        &settings.server_address,
        settings.truenas_username(),
        &settings.api_key,
        &settings.certificate_fingerprint,
    )
    .map_err(|error| error.to_string())?;
    client
        .call(method, params)
        .await
        .map_err(|error| error.to_string())
}

async fn call_job_value(state: &AppState, method: &str, params: Value) -> Result<Value, String> {
    let settings = state.settings.read().await.clone();
    let client = TrueNasClient::new(
        &settings.server_address,
        settings.truenas_username(),
        &settings.api_key,
        &settings.certificate_fingerprint,
    )
    .map_err(|error| error.to_string())?;
    client
        .call_job(method, params)
        .await
        .map_err(|error| error.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::config::Config;
    use crate::state::StoredSettings;
    use futures::{SinkExt, StreamExt};
    use tempfile::TempDir;
    use tokio::net::TcpStream;
    use tokio_tungstenite::tungstenite::Message;
    use tokio_tungstenite::{accept_async, WebSocketStream};

    type TestSocket = WebSocketStream<TcpStream>;

    async fn state(address: &str) -> (AppState, TempDir) {
        let dir = TempDir::new().unwrap();
        let state = AppState::new(Config {
            host: "127.0.0.1".parse().unwrap(),
            port: 0,
            data_dir: dir.path().to_string_lossy().into_owned(),
            session_key: "session".into(),
            dev_mode: true,
        })
        .await
        .unwrap();
        state
            .save_settings(StoredSettings {
                server_address: address.into(),
                api_key: "1-key".into(),
                owner_username: "owner".into(),
                owner_password_hash: "hash".into(),
                session_key: "session".into(),
                ..StoredSettings::default()
            })
            .await
            .unwrap();
        (state, dir)
    }

    async fn read_request(socket: &mut TestSocket) -> Value {
        loop {
            let frame = socket.next().await.unwrap().unwrap();
            if let Message::Text(text) = frame {
                return serde_json::from_str(&text).unwrap();
            }
        }
    }

    async fn action_requests(
        target: &str,
        action: &str,
        values: Value,
        calls: usize,
    ) -> ((bool, String), Vec<Value>) {
        action_requests_with_results(target, action, values, vec![json!(true); calls]).await
    }

    async fn action_requests_with_results(
        target: &str,
        action: &str,
        values: Value,
        results: Vec<Value>,
    ) -> ((bool, String), Vec<Value>) {
        let calls = results.len();
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        let (sender, mut receiver) = tokio::sync::mpsc::unbounded_channel();
        tokio::spawn(async move {
            for result in results {
                let (stream, _) = listener.accept().await.unwrap();
                let sender = sender.clone();
                tokio::spawn(async move {
                    let mut socket = accept_async(stream).await.unwrap();
                    let auth = read_request(&mut socket).await;
                    assert_eq!(auth["method"], "auth.login_ex");
                    socket
                        .send(Message::Text(
                            json!({"jsonrpc":"2.0","id":1,"result":{"response_type":"SUCCESS"}})
                                .to_string(),
                        ))
                        .await
                        .unwrap();
                    let request = read_request(&mut socket).await;
                    let id = request["id"].as_i64().unwrap();
                    socket
                        .send(Message::Text(
                            json!({"jsonrpc":"2.0","id":id,"result":result}).to_string(),
                        ))
                        .await
                        .unwrap();
                    let _ = sender.send(request);
                });
            }
        });
        let (state, _dir) = state(&format!("ws://{address}")).await;
        let result = run_action(&state, target, action, values).await;
        let mut requests = Vec::new();
        for _ in 0..calls {
            requests.push(receiver.recv().await.unwrap());
        }
        (result, requests)
    }

    async fn action_request(target: &str, action: &str, values: Value) -> ((bool, String), Value) {
        let (result, mut requests) = action_requests(target, action, values, 1).await;
        (result, requests.remove(0))
    }

    #[tokio::test]
    async fn snapshot_delete_uses_current_api_shape() {
        let (result, request) =
            action_request("snapshot:tank/data@before", "delete", json!({})).await;
        assert!(result.0);
        assert_eq!(result.1, "Action completed");
        assert_eq!(request["method"], "pool.snapshot.delete");
        assert_eq!(request["params"][0], "tank/data@before");
        assert_eq!(request["params"][1]["recursive"], false);
    }

    #[tokio::test]
    async fn vm_start_uses_numeric_id_and_options() {
        let (result, request) = action_request("vm:17", "start", json!({})).await;
        assert!(result.0);
        assert_eq!(request["method"], "vm.start");
        assert_eq!(request["params"][0], 17);
        assert_eq!(request["params"][1]["overcommit"], false);
    }

    #[tokio::test]
    async fn mkdir_uses_filesystem_api_shape() {
        let (result, request) =
            action_request("files", "mkdir", json!({"path":"/mnt/tank/media/Photos"})).await;
        assert!(result.0);
        assert_eq!(request["method"], "filesystem.mkdir");
        assert_eq!(request["params"][0]["path"], "/mnt/tank/media/Photos");
        assert_eq!(request["params"][0]["options"]["mode"], "755");
    }

    #[tokio::test]
    async fn replication_run_uses_numeric_id() {
        let (result, request) = action_request("replication:9", "run", json!({})).await;
        assert!(result.0);
        assert_eq!(result.1, "Action started");
        assert_eq!(request["method"], "replication.run");
        assert_eq!(request["params"][0], 9);
    }

    #[test]
    fn quota_values_are_parsed_for_truenas() {
        assert_eq!(parse_quota("").unwrap(), None);
        assert_eq!(parse_quota("2 TiB").unwrap(), Some(2 * 1024_i64.pow(4)));
        assert_eq!(parse_quota("1.5 GiB").unwrap(), Some(1610612736));
        assert!(parse_quota("512 MiB").is_err());
        assert!(parse_quota("lots").is_err());
    }

    #[tokio::test]
    async fn snapshot_rollback_does_not_destroy_newer_snapshots_by_default() {
        let (result, request) =
            action_request("snapshot:tank/data@before", "rollback", json!({})).await;
        assert!(result.0);
        assert_eq!(request["method"], "pool.snapshot.rollback");
        assert_eq!(request["params"][1]["recursive"], false);
        assert_eq!(request["params"][1]["force"], false);
    }

    #[tokio::test]
    async fn replication_creation_uses_local_transport() {
        let (result, request) = action_request(
            "replications",
            "create",
            json!({"name":"copy","source":"tank/media","target":"tank/copy"}),
        )
        .await;
        assert!(result.0);
        assert_eq!(request["method"], "replication.create");
        assert_eq!(request["params"][0]["transport"], "LOCAL");
        assert_eq!(request["params"][0]["name_regex"], ".*");
    }

    #[tokio::test]
    async fn remote_replication_is_rejected_until_credentials_are_supported() {
        let (state, _dir) = state("ws://127.0.0.1:1").await;
        let result = run_action(
            &state,
            "replications",
            "create",
            json!({"name":"copy","source":"tank/media","target":"tank/copy","transport":"ssh"}),
        )
        .await;
        assert!(!result.0);
    }

    #[test]
    fn memory_values_are_parsed_for_vms() {
        assert_eq!(parse_memory_mb("4096").unwrap(), 4096);
        assert_eq!(parse_memory_mb("4 GiB").unwrap(), 4096);
        assert_eq!(parse_memory_mb("512 MiB").unwrap(), 512);
        assert!(parse_memory_mb("").is_err());
        assert!(parse_memory_mb("10").is_err());
    }

    #[test]
    fn disk_sizes_default_bare_numbers_to_gib() {
        assert_eq!(parse_disk_size("20").unwrap(), 20 * 1024_i64.pow(3));
        assert_eq!(parse_disk_size("").unwrap(), 20 * 1024_i64.pow(3));
        assert_eq!(parse_disk_size("2 GiB").unwrap(), 2 * 1024_i64.pow(3));
        assert!(parse_disk_size("512 MiB").is_err());
    }

    #[test]
    fn nic_selection_prefers_up_interfaces_with_addresses() {
        let choices = json!({"zzz":"zzz","enp0s2":"enp0s2"});
        let interfaces = json!([
            {"name":"zzz","state":{"link_state":"LINK_STATE_DOWN","aliases":[]}},
            {"name":"enp0s2","state":{"link_state":"LINK_STATE_UP","aliases":[{"type":"INET"}]}}
        ]);
        assert_eq!(choose_nic_attach(&choices, &interfaces).unwrap(), "enp0s2");
    }

    #[tokio::test]
    async fn pool_creation_uses_current_topology_shape() {
        let (result, request) = action_request(
            "storage",
            "create-pool",
            json!({"name":"testpool","layout":"raidz1","disks":"vdb, /dev/vdc vdd"}),
        )
        .await;
        assert!(result.0);
        assert_eq!(request["method"], "pool.create");
        assert_eq!(
            request["params"][0]["topology"]["data"][0]["type"],
            "RAIDZ1"
        );
        assert_eq!(
            request["params"][0]["topology"]["data"][0]["disks"],
            json!(["vdb", "vdc", "vdd"])
        );
    }

    #[tokio::test]
    async fn pool_creation_rejects_duplicate_disks() {
        let (state, _dir) = state("ws://127.0.0.1:1").await;
        let result = run_action(
            &state,
            "storage",
            "create-pool",
            json!({"name":"testpool","layout":"mirror","disks":"vdb vdb"}),
        )
        .await;
        assert!(!result.0);
    }

    #[test]
    fn pool_creation_requires_explicit_duplicate_serial_permission() {
        let values = json!({"name":"testpool","layout":"stripe","disks":"vdb"});
        assert_eq!(text_value(&values, "allow_duplicate_serials"), "");
        let values = json!({"allow_duplicate_serials":"true"});
        assert_eq!(text_value(&values, "allow_duplicate_serials"), "true");
    }

    #[tokio::test]
    async fn job_activity_ids_cannot_be_dismissed_as_alerts() {
        let (state, _dir) = state("ws://127.0.0.1:1").await;
        let result = run_action(&state, "activity:job-12", "dismiss", json!({})).await;
        assert!(!result.0);
    }

    #[tokio::test]
    async fn vm_delete_removes_associated_zvols() {
        let (result, request) = action_request("vm:17", "delete", json!({})).await;
        assert!(result.0);
        assert_eq!(request["method"], "vm.delete");
        assert_eq!(request["params"][1]["zvols"], true);
        assert_eq!(request["params"][1]["force"], false);
    }

    #[tokio::test]
    async fn vm_creation_creates_disk_network_and_display_devices() {
        let (result, requests) = action_requests_with_results(
            "vms",
            "create",
            json!({"name":"testvm","os":"Linux","memory":"4 GiB","cpus":"2","pool":"tank","disk":"20 GiB"}),
            vec![
                json!([{"name":"enp0s2","state":{"link_state":"LINK_STATE_UP","aliases":[{"type":"INET"}]}}]),
                json!({"enp0s2":"enp0s2"}),
                json!({"id":42}),
                json!(true),
                json!(true),
                json!(true),
            ],
        )
        .await;
        assert!(result.0);
        assert_eq!(requests[0]["method"], "interface.query");
        assert_eq!(requests[1]["method"], "vm.device.nic_attach_choices");
        assert_eq!(requests[2]["method"], "vm.create");
        assert_eq!(requests[2]["params"][0]["memory"], 4096);
        assert_eq!(requests[2]["params"][0]["cores"], 2);
        assert_eq!(requests[2]["params"][0]["threads"], 1);
        assert_eq!(requests[3]["method"], "vm.device.create");
        assert_eq!(requests[3]["params"][0]["attributes"]["dtype"], "DISK");
        assert_eq!(
            requests[3]["params"][0]["attributes"]["zvol_volsize"],
            20 * 1024_i64.pow(3)
        );
        assert_eq!(requests[4]["params"][0]["attributes"]["dtype"], "NIC");
        assert_eq!(
            requests[4]["params"][0]["attributes"]["nic_attach"],
            "enp0s2"
        );
        assert_eq!(requests[5]["params"][0]["attributes"]["dtype"], "DISPLAY");
        assert_eq!(requests[5]["params"][0]["attributes"]["type"], "SPICE");
    }

    #[tokio::test]
    async fn vm_creation_rejects_names_truenas_will_reject() {
        let (state, _dir) = state("ws://127.0.0.1:1").await;
        let result = run_action(
            &state,
            "vms",
            "create",
            json!({"name":"bad-name","memory":"4096","cpus":"2","pool":"tank"}),
        )
        .await;
        assert!(!result.0);
    }

    #[tokio::test]
    async fn app_install_configures_docker_before_using_the_catalog_shape() {
        let (result, requests) = action_requests_with_results(
            "apps",
            "install",
            json!({"app":"jellyfin","pool":"tank"}),
            vec![
                json!({"pool":null}),
                json!({"pool":"tank"}),
                json!({"latest_version":"1.0","versions":{"1.0":{"values":{"network":{"web_port":{"port_number":8096}}}}}}),
                json!(true),
            ],
        )
        .await;
        assert!(result.0);
        assert_eq!(requests[0]["method"], "docker.config");
        assert_eq!(requests[1]["method"], "docker.update");
        assert_eq!(requests[1]["params"][0]["pool"], "tank");
        assert_eq!(requests[2]["method"], "catalog.get_app_details");
        assert_eq!(requests[3]["method"], "app.create");
        assert_eq!(requests[3]["params"][0]["catalog_app"], "jellyfin");
        assert_eq!(requests[3]["params"][0]["app_name"], "jellyfin");
        assert_eq!(requests[3]["params"][0]["train"], "stable");
        assert_eq!(requests[3]["params"][0]["version"], "1.0");
        assert_eq!(
            requests[3]["params"][0]["values"]["network"]["web_port"]["port_number"],
            8096
        );
    }

    #[tokio::test]
    async fn app_install_leaves_configured_docker_storage_alone() {
        let (result, requests) = action_requests_with_results(
            "apps",
            "install",
            json!({"app":"jellyfin","pool":"other"}),
            vec![
                json!({"pool":"tank"}),
                json!({"latest_version":"1.0","versions":{"1.0":{"values":{"storage":{"config":{"type":"ix_volume"}}}}}}),
                json!(true),
            ],
        )
        .await;
        assert!(result.0);
        assert_eq!(requests[0]["method"], "docker.config");
        assert_eq!(requests[1]["method"], "catalog.get_app_details");
        assert_eq!(requests[2]["method"], "app.create");
        assert_eq!(
            requests[2]["params"][0]["values"]["storage"]["config"]["type"],
            "ix_volume"
        );
    }

    #[tokio::test]
    async fn folder_creation_uses_dataset_quota_and_current_smb_shape() {
        let (result, requests) = action_requests(
            "folders",
            "create-folder",
            json!({"pool":"tank","name":"media","quota":"2 GiB"}),
            2,
        )
        .await;
        assert!(result.0);
        assert_eq!(requests[0]["method"], "pool.dataset.create");
        assert_eq!(requests[0]["params"][0]["quota"], 2147483648_i64);
        assert_eq!(requests[1]["method"], "sharing.smb.create");
        assert!(requests[1]["params"][0].get("guestok").is_none());
        assert_eq!(requests[1]["params"][0]["purpose"], "DEFAULT_SHARE");
    }

    #[tokio::test]
    async fn user_creation_maps_share_user_fields() {
        let (result, request) = action_request(
            "folders",
            "create-user",
            json!({"username":"sam","password":"secret-password"}),
        )
        .await;
        assert!(result.0);
        assert_eq!(request["method"], "user.create");
        assert_eq!(request["params"][0]["username"], "sam");
        assert_eq!(request["params"][0]["smb"], true);
        assert_eq!(request["params"][0]["shell"], "/usr/sbin/nologin");
        assert_eq!(request["params"][0]["group_create"], true);
    }
}
