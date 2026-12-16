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
        return call(state, "update.check_available", json!([])).await;
    }
    if target == "health" && action == "diagnostics" {
        return call(state, "system.health_check", json!([])).await;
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
            return call(state, method, json!([name])).await;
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
            _ => "",
        };
        if !method.is_empty() {
            let id_value = id.parse::<i64>().unwrap_or(0);
            return call(state, method, json!([id_value])).await;
        }
    }
    if let Some(name) = target.strip_prefix("snapshot:") {
        if action == "delete" {
            return call(state, "pool.snapshot.delete", json!([{"id": name}])).await;
        }
        if action == "rollback" {
            return call(
                state,
                "pool.snapshot.rollback",
                json!([{"id": name, "force": true}]),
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
            return call(state, "pool.scrub", json!([{"name": name}])).await;
        }
    }
    if let Some(name) = target.strip_prefix("replication:") {
        if action == "run" {
            return call(state, "replication.run", json!([{"name": name}])).await;
        }
    }
    if target == "apps" && action == "install" {
        let app = values
            .get("app")
            .and_then(Value::as_str)
            .unwrap_or_default();
        return call(state, "app.create", json!([{"app_name": app, "catalog_app": app, "train": "community", "version": "latest"}])).await;
    }
    (
        false,
        "This action is not implemented by the backend yet".into(),
    )
}

async fn call(state: &AppState, method: &str, params: Value) -> (bool, String) {
    let settings = state.settings.read().await.clone();
    let client = match TrueNasClient::new(
        &settings.server_address,
        &settings.owner_username,
        &settings.api_key,
    ) {
        Ok(client) => client,
        Err(error) => return (false, error.to_string()),
    };
    match client.call(method, params).await {
        Ok(_) => (true, "Action started".into()),
        Err(error) => (false, error.to_string()),
    }
}
