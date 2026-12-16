use futures::{SinkExt, StreamExt};
use serde_json::{json, Value};
use std::path::Path;
use tokio::net::TcpStream;
use tokio::time::{timeout, Duration};
use tokio_tungstenite::tungstenite::Message;
use tokio_tungstenite::{MaybeTlsStream, WebSocketStream};

#[derive(Debug, thiserror::Error)]
pub enum TrueNasError {
    #[error("connection failed: {0}")]
    Connection(String),
    #[error("api error: {0}")]
    Api(String),
    #[error("not configured")]
    NotConfigured,
}

type Socket = WebSocketStream<MaybeTlsStream<TcpStream>>;

pub struct TrueNasClient {
    endpoint: String,
    username: String,
    api_key: String,
}

impl TrueNasClient {
    pub fn new(server_address: &str, username: &str, api_key: &str) -> Result<Self, TrueNasError> {
        if server_address.is_empty() || username.is_empty() || api_key.is_empty() {
            return Err(TrueNasError::NotConfigured);
        }
        Ok(Self {
            endpoint: normalized_endpoint(server_address),
            username: username.to_string(),
            api_key: api_key.to_string(),
        })
    }

    pub async fn call_many(&self, methods: &[&str]) -> Result<Vec<Value>, TrueNasError> {
        let mut socket = connect(&self.endpoint).await?;
        authenticate_api_key(&mut socket, &self.username, &self.api_key).await?;
        let mut results = Vec::new();
        for (index, method) in methods.iter().enumerate() {
            results.push(rpc_call(&mut socket, index as i64 + 2, method, json!([])).await?);
        }
        Ok(results)
    }

    pub async fn call(&self, method: &str, params: Value) -> Result<Value, TrueNasError> {
        let mut socket = connect(&self.endpoint).await?;
        authenticate_api_key(&mut socket, &self.username, &self.api_key).await?;
        rpc_call(&mut socket, 2, method, params).await
    }

    pub async fn upload_file(
        &self,
        directory: &str,
        filename: &str,
        path: &Path,
    ) -> Result<Value, TrueNasError> {
        let target = join_remote_path(directory, filename);
        let data = json!({
            "method": "filesystem.put",
            "params": [target, {"append": false, "mode": null}],
        });
        let file = reqwest::multipart::Part::file(path)
            .await
            .map_err(|error| TrueNasError::Connection(error.to_string()))?
            .file_name(filename.to_string());
        let form = reqwest::multipart::Form::new()
            .part("data", reqwest::multipart::Part::text(data.to_string()))
            .part("file", file);
        let response = http_client()?
            .post(format!("{}/_upload", self.http_origin()))
            .bearer_auth(&self.api_key)
            .multipart(form)
            .send()
            .await
            .map_err(|error| TrueNasError::Connection(error.to_string()))?;
        let status = response.status();
        let body = response
            .text()
            .await
            .map_err(|error| TrueNasError::Connection(error.to_string()))?;
        if !status.is_success() {
            return Err(TrueNasError::Api(format!("upload failed: {body}")));
        }
        Ok(serde_json::from_str(&body).unwrap_or_else(|_| json!(body)))
    }

    pub async fn download_location(
        &self,
        path: &str,
        filename: &str,
    ) -> Result<String, TrueNasError> {
        let result = self
            .call(
                "core.download",
                json!(["filesystem.get", [path], filename, true]),
            )
            .await?;
        let url = result
            .get(1)
            .and_then(Value::as_str)
            .ok_or_else(|| TrueNasError::Api("TrueNAS did not return a download URL".into()))?;
        if url.starts_with("http://") || url.starts_with("https://") {
            Ok(url.to_string())
        } else {
            Ok(format!("{}{}", self.http_origin(), url))
        }
    }

    fn http_origin(&self) -> String {
        let mut origin = self.endpoint.trim_end_matches('/').to_string();
        if let Some(stripped) = origin.strip_suffix("/api/current") {
            origin = stripped.to_string();
        }
        if origin.starts_with("wss://") {
            origin = origin.replacen("wss://", "https://", 1);
        } else if origin.starts_with("ws://") {
            origin = origin.replacen("ws://", "http://", 1);
        }
        origin
    }

    pub async fn create_api_key(
        server_address: &str,
        username: &str,
        password: &str,
        otp_token: Option<&str>,
    ) -> Result<String, TrueNasError> {
        let endpoint = normalized_endpoint(server_address);
        let mut socket = connect(&endpoint).await?;
        let login = authenticate_password(&mut socket, username, password).await?;
        if response_type(&login) == "OTP_REQUIRED" {
            let Some(token) = otp_token.filter(|value| !value.is_empty()) else {
                return Err(TrueNasError::Api("a one-time password is required".into()));
            };
            let continued = rpc_call(
                &mut socket,
                2,
                "auth.login_ex_continue",
                json!([{"mechanism":"OTP_TOKEN","otp_token":token,"login_options":{"user_info":false}}]),
            )
            .await?;
            ensure_success(&continued)?;
        } else {
            ensure_success(&login)?;
        }
        let created = rpc_call(
            &mut socket,
            3,
            "api_key.create",
            json!([{"name":"Prune","username":username,"expires_at":null}]),
        )
        .await?;
        created
            .get("key")
            .and_then(Value::as_str)
            .map(str::to_string)
            .ok_or_else(|| TrueNasError::Api("TrueNAS did not return an API key".into()))
    }
}

async fn connect(endpoint: &str) -> Result<Socket, TrueNasError> {
    let (socket, _) = timeout(
        Duration::from_secs(10),
        tokio_tungstenite::connect_async(endpoint),
    )
    .await
    .map_err(|_| TrueNasError::Connection("connection timed out".into()))?
    .map_err(|e| TrueNasError::Connection(e.to_string()))?;
    Ok(socket)
}

async fn authenticate_api_key(
    socket: &mut Socket,
    username: &str,
    api_key: &str,
) -> Result<(), TrueNasError> {
    let response = rpc_call(
        socket,
        1,
        "auth.login_ex",
        json!([{"mechanism":"API_KEY_PLAIN","username":username,"api_key":api_key,"login_options":{"user_info":false}}]),
    )
    .await?;
    ensure_success(&response)
}

async fn authenticate_password(
    socket: &mut Socket,
    username: &str,
    password: &str,
) -> Result<Value, TrueNasError> {
    rpc_call(
        socket,
        1,
        "auth.login_ex",
        json!([{"mechanism":"PASSWORD_PLAIN","username":username,"password":password,"login_options":{"user_info":false}}]),
    )
    .await
}

fn response_type(response: &Value) -> &str {
    response
        .get("response_type")
        .and_then(Value::as_str)
        .unwrap_or_default()
}

fn ensure_success(response: &Value) -> Result<(), TrueNasError> {
    match response_type(response) {
        "SUCCESS" => Ok(()),
        "OTP_REQUIRED" => Err(TrueNasError::Api("a one-time password is required".into())),
        "EXPIRED" => Err(TrueNasError::Api("the credential is expired".into())),
        "REDIRECT" => Err(TrueNasError::Api(
            "TrueNAS requested a different server".into(),
        )),
        other => Err(TrueNasError::Api(format!("authentication failed: {other}"))),
    }
}

async fn rpc_call(
    socket: &mut Socket,
    id: i64,
    method: &str,
    params: Value,
) -> Result<Value, TrueNasError> {
    send_message(socket, id, method, params).await?;
    loop {
        let frame = timeout(Duration::from_secs(20), socket.next())
            .await
            .map_err(|_| TrueNasError::Connection(format!("timed out waiting for {method}")))?
            .ok_or_else(|| TrueNasError::Connection("connection closed before response".into()))?
            .map_err(|e| TrueNasError::Connection(e.to_string()))?;
        match frame {
            Message::Text(text) => {
                let value: Value =
                    serde_json::from_str(&text).map_err(|e| TrueNasError::Api(e.to_string()))?;
                if value.get("id").and_then(Value::as_i64) != Some(id) {
                    continue;
                }
                if let Some(error) = value.get("error") {
                    return Err(TrueNasError::Api(error.to_string()));
                }
                return Ok(value.get("result").cloned().unwrap_or(Value::Null));
            }
            Message::Ping(bytes) => socket
                .send(Message::Pong(bytes))
                .await
                .map_err(|e| TrueNasError::Connection(e.to_string()))?,
            Message::Close(_) => {
                return Err(TrueNasError::Connection(
                    "connection closed before response".into(),
                ))
            }
            _ => {}
        }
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
    keys.iter()
        .any(|key| value.get(*key).and_then(Value::as_bool).unwrap_or(false))
}

fn http_client() -> Result<reqwest::Client, TrueNasError> {
    reqwest::Client::builder()
        .user_agent(concat!("prune/", env!("CARGO_PKG_VERSION")))
        .build()
        .map_err(|error| TrueNasError::Connection(error.to_string()))
}

pub fn join_remote_path(directory: &str, filename: &str) -> String {
    let clean_name = filename.rsplit(['/', '\\']).next().unwrap_or(filename);
    if directory.ends_with('/') {
        format!("{directory}{clean_name}")
    } else {
        format!("{directory}/{clean_name}")
    }
}

fn normalized_endpoint(server_address: &str) -> String {
    let mut endpoint = server_address.trim_end_matches('/').to_string();
    if endpoint.starts_with("https://") {
        endpoint = endpoint.replacen("https://", "wss://", 1);
    } else if endpoint.starts_with("http://") {
        endpoint = endpoint.replacen("http://", "ws://", 1);
    } else if !endpoint.starts_with("ws://") && !endpoint.starts_with("wss://") {
        endpoint = format!("wss://{endpoint}");
    }
    if !endpoint.ends_with("/api/current") {
        endpoint = format!("{endpoint}/api/current");
    }
    endpoint
}

async fn send_message(
    socket: &mut Socket,
    id: i64,
    method: &str,
    params: Value,
) -> Result<(), TrueNasError> {
    let payload = json!({"jsonrpc":"2.0","id":id,"method":method,"params":params});
    socket
        .send(Message::Text(payload.to_string()))
        .await
        .map_err(|e| TrueNasError::Connection(e.to_string()))
}

#[cfg(test)]
mod tests {
    use super::*;
    use tokio_tungstenite::accept_async;

    type TestSocket = WebSocketStream<TcpStream>;

    async fn mock_server<F>(handler: F) -> String
    where
        F: FnOnce(TestSocket) -> futures::future::BoxFuture<'static, ()> + Send + 'static,
    {
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        tokio::spawn(async move {
            let (stream, _) = listener.accept().await.unwrap();
            let socket = accept_async(stream).await.unwrap();
            handler(socket).await;
        });
        format!("ws://{address}")
    }

    async fn read_request(socket: &mut TestSocket) -> Value {
        loop {
            let frame = socket.next().await.unwrap().unwrap();
            if let Message::Text(text) = frame {
                return serde_json::from_str(&text).unwrap();
            }
        }
    }

    async fn respond(socket: &mut TestSocket, id: i64, result: Value) {
        socket
            .send(Message::Text(
                json!({"jsonrpc":"2.0","id":id,"result":result}).to_string(),
            ))
            .await
            .unwrap();
    }

    #[tokio::test]
    async fn api_key_authentication_uses_login_ex() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                let auth = read_request(&mut socket).await;
                assert_eq!(auth["method"], "auth.login_ex");
                assert_eq!(auth["params"][0]["mechanism"], "API_KEY_PLAIN");
                assert_eq!(auth["params"][0]["username"], "prune");
                respond(&mut socket, 1, json!({"response_type":"SUCCESS"})).await;
                let request = read_request(&mut socket).await;
                assert_eq!(request["method"], "system.info");
                respond(&mut socket, 2, json!({"hostname":"nas"})).await;
            })
        })
        .await;
        let client = TrueNasClient::new(&endpoint, "prune", "key").unwrap();
        let result = client.call("system.info", json!([])).await.unwrap();
        assert_eq!(result["hostname"], "nas");
    }

    #[tokio::test]
    async fn create_api_key_uses_password_and_returns_key() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                let auth = read_request(&mut socket).await;
                assert_eq!(auth["params"][0]["mechanism"], "PASSWORD_PLAIN");
                respond(&mut socket, 1, json!({"response_type":"SUCCESS"})).await;
                let create = read_request(&mut socket).await;
                assert_eq!(create["id"], 3);
                assert_eq!(create["method"], "api_key.create");
                respond(
                    &mut socket,
                    3,
                    json!({"id":4,"name":"Prune","key":"4-secret"}),
                )
                .await;
            })
        })
        .await;
        let key = TrueNasClient::create_api_key(&endpoint, "root", "password", None)
            .await
            .unwrap();
        assert_eq!(key, "4-secret");
    }

    #[tokio::test]
    async fn create_api_key_continues_with_otp() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                read_request(&mut socket).await;
                respond(&mut socket, 1, json!({"response_type":"OTP_REQUIRED"})).await;
                let otp = read_request(&mut socket).await;
                assert_eq!(otp["method"], "auth.login_ex_continue");
                assert_eq!(otp["params"][0]["otp_token"], "123456");
                respond(&mut socket, 2, json!({"response_type":"SUCCESS"})).await;
                read_request(&mut socket).await;
                respond(&mut socket, 3, json!({"key":"4-secret"})).await;
            })
        })
        .await;
        let key = TrueNasClient::create_api_key(&endpoint, "root", "password", Some("123456"))
            .await
            .unwrap();
        assert_eq!(key, "4-secret");
    }

    #[tokio::test]
    async fn missing_otp_is_an_error() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                read_request(&mut socket).await;
                respond(&mut socket, 1, json!({"response_type":"OTP_REQUIRED"})).await;
            })
        })
        .await;
        let error = TrueNasClient::create_api_key(&endpoint, "root", "password", None)
            .await
            .unwrap_err();
        assert!(error.to_string().contains("one-time password"));
    }

    #[test]
    fn normalizes_endpoints() {
        assert_eq!(
            normalized_endpoint("https://nas.local/"),
            "wss://nas.local/api/current"
        );
        assert_eq!(
            normalized_endpoint("http://nas.local"),
            "ws://nas.local/api/current"
        );
        assert_eq!(
            normalized_endpoint("nas.local"),
            "wss://nas.local/api/current"
        );
    }
}
