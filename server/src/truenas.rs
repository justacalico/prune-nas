use futures::{SinkExt, StreamExt};
use serde_json::{json, Value};
use tokio_tungstenite::tungstenite::Message;

#[derive(Debug, thiserror::Error)]
pub enum TrueNasError {
    #[error("connection failed: {0}")]
    Connection(String),
    #[error("api error: {0}")]
    Api(String),
    #[error("not configured")]
    NotConfigured,
}

pub struct TrueNasClient {
    endpoint: String,
    api_key: String,
}

impl TrueNasClient {
    pub fn new(server_address: &str, api_key: &str) -> Result<Self, TrueNasError> {
        if server_address.is_empty() || api_key.is_empty() {
            return Err(TrueNasError::NotConfigured);
        }
        Ok(Self { endpoint: normalized_endpoint(server_address), api_key: api_key.to_string() })
    }

    pub async fn call_many(&self, methods: &[&str]) -> Result<Vec<Value>, TrueNasError> {
        let (mut socket, _) = tokio_tungstenite::connect_async(&self.endpoint).await.map_err(|e| TrueNasError::Connection(e.to_string()))?;
        let mut next_id = 1_i64;
        self.send(&mut socket, next_id, "auth.login_with_api_key", json!([self.api_key])).await?;
        next_id += 1;
        let mut pending = methods.len();
        let mut results = Vec::new();
        while let Some(frame) = socket.next().await {
            let frame = frame.map_err(|e| TrueNasError::Connection(e.to_string()))?;
            if frame != Message::Ping(vec![]) && frame != Message::Pong(vec![]) {
                if let Message::Text(text) = frame {
                    let value: Value = serde_json::from_str(&text).map_err(|e| TrueNasError::Api(e.to_string()))?;
                    if value.get("error").is_some() {
                        return Err(TrueNasError::Api(value["error"].to_string()));
                    }
                    if value.get("msg").and_then(Value::as_str) == Some("connected") || value.get("msg").and_then(Value::as_str) == Some("result") {
                        if value.get("id").and_then(Value::as_i64) == Some(1) {
                            if value.get("result").and_then(Value::as_bool) != Some(true) {
                                return Err(TrueNasError::Api("authentication failed".into()));
                            }
                            for method in methods {
                                self.send(&mut socket, next_id, method, json!([])).await?;
                                next_id += 1;
                            }
                            continue;
                        }
                        results.push(value.get("result").cloned().unwrap_or(Value::Null));
                        pending = pending.saturating_sub(1);
                        if pending == 0 {
                            break;
                        }
                    }
                }
            }
        }
        Ok(results)
    }


    pub async fn create_api_key(server_address: &str, username: &str, password: &str) -> Result<String, TrueNasError> {
        let endpoint = normalized_endpoint(server_address);
        let (mut socket, _) = tokio_tungstenite::connect_async(&endpoint).await.map_err(|e| TrueNasError::Connection(e.to_string()))?;
        send_message(&mut socket, 1, "auth.login", json!([username, password, null])).await?;
        send_message(&mut socket, 2, "api_key.create", json!([{"name":"Prune","username":username,"expires_at":null}])).await?;
        while let Some(frame) = socket.next().await {
            let frame = frame.map_err(|e| TrueNasError::Connection(e.to_string()))?;
            let Message::Text(text) = frame else { continue };
            let value: Value = serde_json::from_str(&text).map_err(|e| TrueNasError::Api(e.to_string()))?;
            if let Some(error) = value.get("error") {
                return Err(TrueNasError::Api(error.to_string()));
            }
            if value.get("id").and_then(Value::as_i64) == Some(1) && value.get("result").and_then(Value::as_bool) != Some(true) {
                return Err(TrueNasError::Api("administrator login failed".into()));
            }
            if value.get("id").and_then(Value::as_i64) == Some(2) {
                return value.get("result").and_then(|result| result.get("key")).and_then(Value::as_str).map(str::to_string).ok_or_else(|| TrueNasError::Api("TrueNAS did not return an API key".into()));
            }
        }
        Err(TrueNasError::Connection("connection closed before API key creation".into()))
    }

    pub async fn call(&self, method: &str, params: Value) -> Result<Value, TrueNasError> {
        let (mut socket, _) = tokio_tungstenite::connect_async(&self.endpoint).await.map_err(|e| TrueNasError::Connection(e.to_string()))?;
        self.send(&mut socket, 1, "auth.login_with_api_key", json!([self.api_key])).await?;
        self.send(&mut socket, 2, method, params).await?;
        while let Some(frame) = socket.next().await {
            let frame = frame.map_err(|e| TrueNasError::Connection(e.to_string()))?;
            if let Message::Text(text) = frame {
                let value: Value = serde_json::from_str(&text).map_err(|e| TrueNasError::Api(e.to_string()))?;
                if value.get("error").is_some() {
                    return Err(TrueNasError::Api(value["error"].to_string()));
                }
                if value.get("id").and_then(Value::as_i64) == Some(2) {
                    return Ok(value.get("result").cloned().unwrap_or(Value::Null));
                }
            }
        }
        Err(TrueNasError::Connection("connection closed before response".into()))
    }

    async fn send(&self, socket: &mut tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>>, id: i64, method: &str, params: Value) -> Result<(), TrueNasError> {
        send_message(socket, id, method, params).await
    }
}

pub fn array(value: &Value) -> Vec<Value> {
    value.as_array().cloned().unwrap_or_default()
}

pub fn text(value: &Value, keys: &[&str]) -> String {
    for key in keys {
        if let Some(found) = value.get(*key).and_then(Value::as_str) {
            return found.to_string();
        }
    }
    String::new()
}

pub fn integer(value: &Value, keys: &[&str]) -> i64 {
    for key in keys {
        if let Some(found) = value.get(*key).and_then(Value::as_i64) {
            return found;
        }
        if let Some(found) = value.get(*key).and_then(Value::as_u64) {
            return found as i64;
        }
    }
    0
}

pub fn boolean(value: &Value, keys: &[&str]) -> bool {
    keys.iter().any(|key| value.get(*key).and_then(Value::as_bool).unwrap_or(false))
}

fn normalized_endpoint(server_address: &str) -> String {
    let mut endpoint = server_address.trim_end_matches('/').to_string();
    if endpoint.starts_with("https://") {
        endpoint = endpoint.replacen("https://", "wss://", 1);
    } else if endpoint.starts_with("http://") {
        endpoint = endpoint.replacen("http://", "ws://", 1);
    }
    if !endpoint.ends_with("/api/current") {
        endpoint = format!("{endpoint}/api/current");
    }
    endpoint
}

async fn send_message(socket: &mut tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>>, id: i64, method: &str, params: Value) -> Result<(), TrueNasError> {
    let payload = json!({"jsonrpc":"2.0","id":id,"method":method,"params":params});
    socket.send(Message::Text(payload.to_string())).await.map_err(|e| TrueNasError::Connection(e.to_string()))
}
