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
            let id_value = id.parse::<i64>().unwrap_or(0);
            let params = match action {
                "start" => json!([id_value, {"overcommit":false}]),
                "stop" => json!([id_value, {"force":false,"force_after_timeout":false}]),
                "delete" => json!([id_value, {"zvols":false,"force":false}]),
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
            let id = name.parse::<i64>().unwrap_or(0);
            return call(state, "replication.run", json!([id])).await;
        }
    }
    if action == "dismiss" && target.starts_with("activity:") {
        let id = target.strip_prefix("activity:").unwrap_or_default();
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
        if !matches!(transport.as_str(), "LOCAL" | "SSH" | "SSH+NETCAT") {
            return (false, "use a LOCAL, SSH or SSH+NETCAT transport".into());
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
        let app = values
            .get("app")
            .and_then(Value::as_str)
            .unwrap_or_default();
        return call(
            state,
            "app.create",
            json!([{
                "app_name": app,
                "catalog_app": app,
                "train": "stable",
                "version": "latest",
                "values": {}
            }]),
        )
        .await;
    }
    (
        false,
        "This action is not implemented by the backend yet".into(),
    )
}

fn parse_quota(input: &str) -> Result<Option<i64>, String> {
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
        .map_err(|_| "enter a quota such as 2 TiB or 500 GiB".to_string())?;
    if amount <= 0.0 {
        return Err("enter a positive quota".into());
    }
    let unit = input[split..].trim().to_ascii_lowercase().replace(' ', "");
    let multiplier = match unit.as_str() {
        "" | "b" => 1.0,
        "k" | "kb" | "kib" => 1024.0,
        "m" | "mb" | "mib" => 1024.0_f64.powi(2),
        "g" | "gb" | "gib" => 1024.0_f64.powi(3),
        "t" | "tb" | "tib" => 1024.0_f64.powi(4),
        _ => return Err("enter a quota such as 2 TiB or 500 GiB".into()),
    };
    let bytes = (amount * multiplier) as i64;
    if bytes < 1024 * 1024 * 1024 {
        return Err("TrueNAS quotas must be at least 1 GiB".into());
    }
    Ok(Some(bytes))
}

fn text_value(values: &Value, key: &str) -> String {
    values
        .get(key)
        .and_then(Value::as_str)
        .unwrap_or_default()
        .to_string()
}

async fn call(state: &AppState, method: &str, params: Value) -> (bool, String) {
    let settings = state.settings.read().await.clone();
    let client = match TrueNasClient::new(
        &settings.server_address,
        &settings.owner_username,
        &settings.api_key,
        &settings.certificate_fingerprint,
    ) {
        Ok(client) => client,
        Err(error) => return (false, error.to_string()),
    };
    match client.call(method, params).await {
        Ok(_) => (true, "Action started".into()),
        Err(error) => (false, error.to_string()),
    }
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
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        let (sender, mut receiver) = tokio::sync::mpsc::unbounded_channel();
        tokio::spawn(async move {
            for _ in 0..calls {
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
                            json!({"jsonrpc":"2.0","id":id,"result":true}).to_string(),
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
    async fn replication_creation_preserves_the_selected_transport() {
        let (result, request) = action_request(
            "replications",
            "create",
            json!({"name":"copy","source":"tank/media","target":"tank/copy","transport":"ssh"}),
        )
        .await;
        assert!(result.0);
        assert_eq!(request["method"], "replication.create");
        assert_eq!(request["params"][0]["transport"], "SSH");
        assert_eq!(request["params"][0]["name_regex"], ".*");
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
    }
}
