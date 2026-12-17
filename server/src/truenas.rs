use futures::{SinkExt, StreamExt};
use rustls::client::danger::{HandshakeSignatureValid, ServerCertVerified, ServerCertVerifier};
use rustls::pki_types::{CertificateDer, ServerName, UnixTime};
use rustls::{DigitallySignedStruct, Error as RustlsError, SignatureScheme};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::path::Path;
use std::sync::{Arc, Mutex};
use tokio::net::TcpStream;
use tokio::time::{timeout, Duration};
use tokio_tungstenite::tungstenite::Message;
use tokio_tungstenite::{Connector, MaybeTlsStream, WebSocketStream};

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
    certificate_fingerprint: String,
}

pub struct CertificateProbe {
    pub fingerprint: String,
    pub requires_trust: bool,
}

#[derive(Debug)]
pub struct ApiKeyCredentials {
    pub username: String,
    pub key: String,
}

const SERVICE_USERNAME: &str = "prune";
const SERVICE_FULL_NAME: &str = "Prune service account";
const SERVICE_KEY_NAME: &str = "Prune service";
const NO_LOGIN_SHELL: &str = "/usr/sbin/nologin";
const EMPTY_HOME: &str = "/var/empty";

impl TrueNasClient {
    pub fn new(
        server_address: &str,
        username: &str,
        api_key: &str,
        certificate_fingerprint: &str,
    ) -> Result<Self, TrueNasError> {
        if server_address.is_empty() || username.is_empty() || api_key.is_empty() {
            return Err(TrueNasError::NotConfigured);
        }
        let certificate_fingerprint = normalize_fingerprint(certificate_fingerprint);
        if !certificate_fingerprint.is_empty() && !valid_fingerprint(&certificate_fingerprint) {
            return Err(TrueNasError::Api(
                "the certificate fingerprint is invalid".into(),
            ));
        }
        Ok(Self {
            endpoint: normalized_endpoint(server_address),
            username: username.to_string(),
            api_key: api_key.to_string(),
            certificate_fingerprint,
        })
    }

    pub async fn call_many(&self, methods: &[&str]) -> Result<Vec<Value>, TrueNasError> {
        let mut socket = connect(
            &self.endpoint,
            pinned_fingerprint(&self.certificate_fingerprint),
        )
        .await?;
        authenticate_api_key(&mut socket, &self.username, &self.api_key).await?;
        let mut results = Vec::new();
        for (index, method) in methods.iter().enumerate() {
            match rpc_call(&mut socket, index as i64 + 2, method, json!([])).await {
                Ok(result) => results.push(result),
                Err(_) => {
                    tracing::warn!(method, "dashboard query failed");
                    results.push(Value::Null);
                }
            }
        }
        Ok(results)
    }

    pub async fn call(&self, method: &str, params: Value) -> Result<Value, TrueNasError> {
        let mut socket = connect(
            &self.endpoint,
            pinned_fingerprint(&self.certificate_fingerprint),
        )
        .await?;
        authenticate_api_key(&mut socket, &self.username, &self.api_key).await?;
        rpc_call(&mut socket, 2, method, params).await
    }

    pub async fn call_job(&self, method: &str, params: Value) -> Result<Value, TrueNasError> {
        let mut socket = connect(
            &self.endpoint,
            pinned_fingerprint(&self.certificate_fingerprint),
        )
        .await?;
        authenticate_api_key(&mut socket, &self.username, &self.api_key).await?;
        let result = rpc_call(&mut socket, 2, method, params).await?;
        if let Some(job_id) = result.as_i64() {
            return wait_for_job_on_socket(&mut socket, job_id).await;
        }
        Ok(result)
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
        let response = http_client(pinned_fingerprint(&self.certificate_fingerprint))?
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
        let body: Value = serde_json::from_str(&body).unwrap_or_else(|_| json!(body));
        let Some(job_id) = body.get("job_id").and_then(Value::as_i64) else {
            return Ok(body);
        };
        self.wait_for_job(job_id).await
    }

    pub async fn realtime(&self) -> Result<Value, TrueNasError> {
        let mut socket = connect(
            &self.endpoint,
            pinned_fingerprint(&self.certificate_fingerprint),
        )
        .await?;
        authenticate_api_key(&mut socket, &self.username, &self.api_key).await?;
        rpc_call(
            &mut socket,
            2,
            "core.subscribe",
            json!(["reporting.realtime:{\"interval\":2}"]),
        )
        .await?;
        loop {
            let frame = timeout(Duration::from_secs(7), socket.next())
                .await
                .map_err(|_| {
                    TrueNasError::Connection("timed out waiting for realtime metrics".into())
                })?
                .ok_or_else(|| {
                    TrueNasError::Connection("connection closed before realtime metrics".into())
                })?
                .map_err(|error| TrueNasError::Connection(error.to_string()))?;
            match frame {
                Message::Text(frame_text) => {
                    let value: Value = serde_json::from_str(&frame_text)
                        .map_err(|error| TrueNasError::Api(error.to_string()))?;
                    if value.get("method").and_then(Value::as_str) == Some("collection_update") {
                        let params = value.get("params").cloned().unwrap_or(Value::Null);
                        let collection = text(&params, &["collection"]);
                        if collection.starts_with("reporting.realtime") {
                            return Ok(params.get("fields").cloned().unwrap_or(Value::Null));
                        }
                    }
                }
                Message::Ping(bytes) => socket
                    .send(Message::Pong(bytes))
                    .await
                    .map_err(|error| TrueNasError::Connection(error.to_string()))?,
                Message::Close(_) => {
                    return Err(TrueNasError::Connection(
                        "connection closed before realtime metrics".into(),
                    ))
                }
                _ => {}
            }
        }
    }

    pub async fn wait_for_job(&self, job_id: i64) -> Result<Value, TrueNasError> {
        let mut socket = connect(
            &self.endpoint,
            pinned_fingerprint(&self.certificate_fingerprint),
        )
        .await?;
        authenticate_api_key(&mut socket, &self.username, &self.api_key).await?;
        wait_for_job_on_socket(&mut socket, job_id).await
    }

    pub async fn download_content(
        &self,
        location: &str,
    ) -> Result<reqwest::Response, TrueNasError> {
        http_client(pinned_fingerprint(&self.certificate_fingerprint))?
            .get(location)
            .send()
            .await
            .map_err(|error| TrueNasError::Connection(error.to_string()))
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

    pub async fn probe_certificate(server_address: &str) -> Result<CertificateProbe, TrueNasError> {
        let endpoint = normalized_endpoint(server_address);
        if connect(&endpoint, None).await.is_ok() {
            return Ok(CertificateProbe {
                fingerprint: String::new(),
                requires_trust: false,
            });
        }
        let captured = Arc::new(Mutex::new(None));
        let verification = CertificateVerification {
            fingerprint: None,
            observed: Some(captured.clone()),
        };
        let connector = certificate_connector(verification)?;
        let _ = timeout(
            Duration::from_secs(10),
            tokio_tungstenite::connect_async_tls_with_config(
                &endpoint,
                None,
                false,
                Some(connector),
            ),
        )
        .await;
        let fingerprint = captured.lock().ok().and_then(|value| value.clone());
        match fingerprint {
            Some(fingerprint) => Ok(CertificateProbe {
                fingerprint,
                requires_trust: true,
            }),
            None => Err(TrueNasError::Connection(
                "could not inspect the server certificate".into(),
            )),
        }
    }

    pub async fn create_api_key(
        server_address: &str,
        username: &str,
        password: &str,
        otp_token: Option<&str>,
        certificate_fingerprint: Option<&str>,
    ) -> Result<ApiKeyCredentials, TrueNasError> {
        let endpoint = normalized_endpoint(server_address);
        let mut socket = connect(&endpoint, certificate_fingerprint).await?;
        let login = authenticate_password(&mut socket, username, password).await?;
        let mut request_id = 2;
        if response_type(&login) == "OTP_REQUIRED" {
            let Some(token) = otp_token.filter(|value| !value.is_empty()) else {
                return Err(TrueNasError::Api("a one-time password is required".into()));
            };
            let continued = rpc_call(
                &mut socket,
                request_id,
                "auth.login_ex_continue",
                json!([{"mechanism":"OTP_TOKEN","otp_token":token,"login_options":{"user_info":false}}]),
            )
            .await?;
            request_id += 1;
            ensure_success(&continued)?;
        } else {
            ensure_success(&login)?;
        }
        ensure_service_account(&mut socket, &mut request_id).await?;
        let key = create_or_reset_service_key(&mut socket, &mut request_id).await?;
        Ok(ApiKeyCredentials {
            username: SERVICE_USERNAME.into(),
            key,
        })
    }
}

async fn ensure_service_account(
    socket: &mut Socket,
    request_id: &mut i64,
) -> Result<(), TrueNasError> {
    let groups = rpc_call(
        socket,
        *request_id,
        "group.query",
        json!([[
            ["group", "=", "builtin_administrators"],
            ["local", "=", true]
        ]]),
    )
    .await?;
    *request_id += 1;
    let admin_group = array(&groups).into_iter().next().ok_or_else(|| {
        TrueNasError::Api("TrueNAS does not have the builtin administrators group".into())
    })?;
    let admin_group_id = integer(&admin_group, &["id"]);
    let users = rpc_call(
        socket,
        *request_id,
        "user.query",
        json!([[["username", "=", SERVICE_USERNAME], ["local", "=", true]]]),
    )
    .await?;
    *request_id += 1;
    let Some(user) = array(&users).into_iter().next() else {
        rpc_call(
            socket,
            *request_id,
            "user.create",
            json!([{
                "username": SERVICE_USERNAME,
                "full_name": SERVICE_FULL_NAME,
                "group_create": true,
                "groups": [admin_group_id],
                "password_disabled": true,
                "smb": false,
                "shell": NO_LOGIN_SHELL,
                "home": EMPTY_HOME,
                "ssh_password_enabled": false,
                "home_create": false
            }]),
        )
        .await?;
        *request_id += 1;
        return Ok(());
    };
    if text(&user, &["full_name"]) != SERVICE_FULL_NAME {
        return Err(TrueNasError::Api(format!(
            "a TrueNAS user named {SERVICE_USERNAME} already exists; rename it before setting up Prune"
        )));
    }
    let mut user_groups = array(user.get("groups").unwrap_or(&Value::Null));
    let has_admin_group = user_groups
        .iter()
        .any(|group| group.as_i64() == Some(admin_group_id));
    if !has_admin_group {
        user_groups.push(json!(admin_group_id));
    }
    let service_ready = has_admin_group
        && boolean(&user, &["password_disabled"])
        && !boolean(&user, &["smb"])
        && text(&user, &["shell"]) == NO_LOGIN_SHELL
        && text(&user, &["home"]) == EMPTY_HOME
        && !boolean(&user, &["ssh_password_enabled"]);
    if !service_ready {
        rpc_call(
            socket,
            *request_id,
            "user.update",
            json!([
                integer(&user, &["id"]),
                {
                    "groups": user_groups,
                    "password_disabled": true,
                    "smb": false,
                    "shell": NO_LOGIN_SHELL,
                    "home": EMPTY_HOME,
                    "ssh_password_enabled": false
                }
            ]),
        )
        .await?;
        *request_id += 1;
    }
    Ok(())
}

async fn create_or_reset_service_key(
    socket: &mut Socket,
    request_id: &mut i64,
) -> Result<String, TrueNasError> {
    let keys = rpc_call(
        socket,
        *request_id,
        "api_key.query",
        json!([[["name", "=", SERVICE_KEY_NAME]]]),
    )
    .await?;
    *request_id += 1;
    if let Some(existing) = array(&keys).into_iter().next() {
        if text(&existing, &["username"]) != SERVICE_USERNAME {
            return Err(TrueNasError::Api(format!(
                "a TrueNAS API key named {SERVICE_KEY_NAME} already belongs to another user"
            )));
        }
        let updated = rpc_call(
            socket,
            *request_id,
            "api_key.update",
            json!([integer(&existing, &["id"]), {"reset": true}]),
        )
        .await?;
        *request_id += 1;
        return updated
            .get("key")
            .and_then(Value::as_str)
            .map(str::to_string)
            .ok_or_else(|| TrueNasError::Api("TrueNAS did not return an API key".into()));
    }
    let created = rpc_call(
        socket,
        *request_id,
        "api_key.create",
        json!([{"name":SERVICE_KEY_NAME,"username":SERVICE_USERNAME,"expires_at":null}]),
    )
    .await?;
    *request_id += 1;
    created
        .get("key")
        .and_then(Value::as_str)
        .map(str::to_string)
        .ok_or_else(|| TrueNasError::Api("TrueNAS did not return an API key".into()))
}

async fn connect(
    endpoint: &str,
    certificate_fingerprint: Option<&str>,
) -> Result<Socket, TrueNasError> {
    let connector = certificate_fingerprint
        .filter(|fingerprint| !fingerprint.is_empty())
        .map(|fingerprint| {
            certificate_connector(CertificateVerification {
                fingerprint: Some(fingerprint.to_string()),
                observed: None,
            })
        })
        .transpose()?;
    let (socket, _) = timeout(
        Duration::from_secs(10),
        tokio_tungstenite::connect_async_tls_with_config(endpoint, None, false, connector),
    )
    .await
    .map_err(|_| TrueNasError::Connection("connection timed out".into()))?
    .map_err(|e| TrueNasError::Connection(e.to_string()))?;
    Ok(socket)
}

#[derive(Clone, Debug)]
struct CertificateVerification {
    fingerprint: Option<String>,
    observed: Option<Arc<Mutex<Option<String>>>>,
}

#[derive(Debug)]
struct PinnedVerifier {
    verification: CertificateVerification,
    algorithms: rustls::crypto::WebPkiSupportedAlgorithms,
}

impl ServerCertVerifier for PinnedVerifier {
    fn verify_server_cert(
        &self,
        end_entity: &CertificateDer<'_>,
        _intermediates: &[CertificateDer<'_>],
        _server_name: &ServerName<'_>,
        _ocsp_response: &[u8],
        _now: UnixTime,
    ) -> Result<ServerCertVerified, RustlsError> {
        let fingerprint = certificate_fingerprint(end_entity.as_ref());
        if let Some(captured) = &self.verification.observed {
            if let Ok(mut stored) = captured.lock() {
                *stored = Some(fingerprint.clone());
            }
        }
        if let Some(expected) = &self.verification.fingerprint {
            if normalize_fingerprint(expected) != fingerprint {
                return Err(RustlsError::General(
                    "TrueNAS certificate fingerprint does not match".into(),
                ));
            }
        }
        Ok(ServerCertVerified::assertion())
    }

    fn verify_tls12_signature(
        &self,
        message: &[u8],
        cert: &CertificateDer<'_>,
        dss: &DigitallySignedStruct,
    ) -> Result<HandshakeSignatureValid, RustlsError> {
        rustls::crypto::verify_tls12_signature(message, cert, dss, &self.algorithms)
    }

    fn verify_tls13_signature(
        &self,
        message: &[u8],
        cert: &CertificateDer<'_>,
        dss: &DigitallySignedStruct,
    ) -> Result<HandshakeSignatureValid, RustlsError> {
        rustls::crypto::verify_tls13_signature(message, cert, dss, &self.algorithms)
    }

    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        self.algorithms.supported_schemes()
    }
}

fn certificate_connector(verification: CertificateVerification) -> Result<Connector, TrueNasError> {
    #[allow(deprecated)]
    let provider = rustls::crypto::ring::default_provider();
    let verifier = PinnedVerifier {
        verification,
        algorithms: provider.signature_verification_algorithms,
    };
    let config = rustls::ClientConfig::builder_with_provider(provider.into())
        .with_safe_default_protocol_versions()
        .map_err(|error| TrueNasError::Connection(error.to_string()))?
        .dangerous()
        .with_custom_certificate_verifier(Arc::new(verifier))
        .with_no_client_auth();
    Ok(Connector::Rustls(Arc::new(config)))
}

fn certificate_fingerprint(certificate: &[u8]) -> String {
    Sha256::digest(certificate)
        .iter()
        .map(|byte| format!("{byte:02x}"))
        .collect()
}

pub fn normalize_fingerprint(fingerprint: &str) -> String {
    fingerprint
        .chars()
        .filter(|character| !matches!(character, ':' | ' ' | '-'))
        .collect::<String>()
        .to_lowercase()
}

pub fn valid_fingerprint(fingerprint: &str) -> bool {
    fingerprint.len() == 64
        && fingerprint
            .chars()
            .all(|character| character.is_ascii_hexdigit())
}

fn pinned_fingerprint(fingerprint: &str) -> Option<&str> {
    if fingerprint.is_empty() {
        None
    } else {
        Some(fingerprint)
    }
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

fn rpc_error_text(error: &Value) -> String {
    error
        .get("data")
        .and_then(|data| data.get("reason"))
        .and_then(Value::as_str)
        .or_else(|| error.get("message").and_then(Value::as_str))
        .unwrap_or("TrueNAS API error")
        .to_string()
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
                    return Err(TrueNasError::Api(rpc_error_text(error)));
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

fn http_client(certificate_fingerprint: Option<&str>) -> Result<reqwest::Client, TrueNasError> {
    let builder =
        reqwest::Client::builder().user_agent(concat!("prune/", env!("CARGO_PKG_VERSION")));
    let builder = if let Some(fingerprint) = certificate_fingerprint {
        let connector = certificate_connector(CertificateVerification {
            fingerprint: Some(fingerprint.to_string()),
            observed: None,
        })?;
        let Connector::Rustls(config) = connector else {
            return Err(TrueNasError::Connection("TLS configuration failed".into()));
        };
        builder.use_preconfigured_tls(config.as_ref().clone())
    } else {
        builder
    };
    builder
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

async fn wait_for_job_on_socket(socket: &mut Socket, job_id: i64) -> Result<Value, TrueNasError> {
    let deadline = tokio::time::Instant::now() + Duration::from_secs(30 * 60);
    let mut request_id = 3;
    while tokio::time::Instant::now() < deadline {
        let jobs = rpc_call(
            socket,
            request_id,
            "core.get_jobs",
            json!([[["id", "=", job_id]]]),
        )
        .await?;
        request_id += 1;
        if let Some(job) = jobs.as_array().and_then(|jobs| jobs.first()) {
            let state = job.get("state").and_then(Value::as_str).unwrap_or_default();
            match state {
                "SUCCESS" => return Ok(job.get("result").cloned().unwrap_or(Value::Null)),
                "FAILED" | "ABORTED" => {
                    let error = job
                        .get("error")
                        .and_then(Value::as_str)
                        .or_else(|| job.get("exception").and_then(Value::as_str))
                        .unwrap_or("TrueNAS job failed");
                    return Err(TrueNasError::Api(error.to_string()));
                }
                _ => {}
            }
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    Err(TrueNasError::Connection(
        "timed out waiting for TrueNAS job".into(),
    ))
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
        let client = TrueNasClient::new(&endpoint, "prune", "key", "").unwrap();
        let result = client.call("system.info", json!([])).await.unwrap();
        assert_eq!(result["hostname"], "nas");
    }

    #[tokio::test]
    async fn dashboard_queries_keep_partial_results_after_one_failure() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                read_request(&mut socket).await;
                respond(&mut socket, 1, json!({"response_type":"SUCCESS"})).await;
                read_request(&mut socket).await;
                respond(&mut socket, 2, json!({"hostname":"nas"})).await;
                read_request(&mut socket).await;
                socket
                    .send(Message::Text(
                        json!({"jsonrpc":"2.0","id":3,"error":{"message":"failed"}}).to_string(),
                    ))
                    .await
                    .unwrap();
                read_request(&mut socket).await;
                respond(&mut socket, 4, json!([{"name":"tank"}])).await;
            })
        })
        .await;
        let client = TrueNasClient::new(&endpoint, "prune", "key", "").unwrap();
        let results = client
            .call_many(&["system.info", "bad.method", "pool.query"])
            .await
            .unwrap();
        assert_eq!(results[0]["hostname"], "nas");
        assert!(results[1].is_null());
        assert_eq!(results[2][0]["name"], "tank");
    }

    async fn provision_new_service_account(socket: &mut TestSocket) {
        loop {
            let request = read_request(socket).await;
            let id = request["id"].as_i64().unwrap();
            match request["method"].as_str().unwrap() {
                "group.query" => {
                    respond(
                        socket,
                        id,
                        json!([{"id":40,"group":"builtin_administrators","roles":["FULL_ADMIN"]}]),
                    )
                    .await;
                }
                "user.query" => respond(socket, id, json!([])).await,
                "user.create" => {
                    let user = &request["params"][0];
                    assert_eq!(user["username"], "prune");
                    assert_eq!(user["full_name"], "Prune service account");
                    assert_eq!(user["groups"], json!([40]));
                    assert_eq!(user["password_disabled"], true);
                    assert_eq!(user["smb"], false);
                    assert_eq!(user["shell"], "/usr/sbin/nologin");
                    respond(socket, id, json!({"id":72})).await;
                }
                "api_key.query" => respond(socket, id, json!([])).await,
                "api_key.create" => {
                    let key = &request["params"][0];
                    assert_eq!(key["name"], "Prune service");
                    assert_eq!(key["username"], "prune");
                    respond(socket, id, json!({"id":24,"key":"24-secret"})).await;
                    break;
                }
                method => panic!("unexpected provisioning method {method}"),
            }
        }
    }

    #[tokio::test]
    async fn create_api_key_provisions_service_account_and_returns_key() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                let auth = read_request(&mut socket).await;
                assert_eq!(auth["params"][0]["mechanism"], "PASSWORD_PLAIN");
                respond(&mut socket, 1, json!({"response_type":"SUCCESS"})).await;
                provision_new_service_account(&mut socket).await;
            })
        })
        .await;
        let credentials = TrueNasClient::create_api_key(&endpoint, "root", "password", None, None)
            .await
            .unwrap();
        assert_eq!(credentials.username, "prune");
        assert_eq!(credentials.key, "24-secret");
    }

    #[tokio::test]
    async fn create_api_key_resets_existing_service_key() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                read_request(&mut socket).await;
                respond(&mut socket, 1, json!({"response_type":"SUCCESS"})).await;
                loop {
                    let request = read_request(&mut socket).await;
                    let id = request["id"].as_i64().unwrap();
                    match request["method"].as_str().unwrap() {
                        "group.query" => {
                            respond(&mut socket, id, json!([{"id":40}])).await;
                        }
                        "user.query" => {
                            respond(
                                &mut socket,
                                id,
                                json!([{
                                    "id":72,
                                    "full_name":"Prune service account",
                                    "groups":[40],
                                    "password_disabled":true,
                                    "smb":false,
                                    "shell":"/usr/sbin/nologin",
                                    "home":"/var/empty",
                                    "ssh_password_enabled":false
                                }]),
                            )
                            .await;
                        }
                        "api_key.query" => {
                            respond(
                                &mut socket,
                                id,
                                json!([{"id":24,"username":"prune","name":"Prune service"}]),
                            )
                            .await;
                        }
                        "api_key.update" => {
                            assert_eq!(request["params"][0], 24);
                            assert_eq!(request["params"][1]["reset"], true);
                            respond(&mut socket, id, json!({"id":24,"key":"24-reset"})).await;
                            break;
                        }
                        method => panic!("unexpected existing service method {method}"),
                    }
                }
            })
        })
        .await;
        let credentials = TrueNasClient::create_api_key(&endpoint, "root", "password", None, None)
            .await
            .unwrap();
        assert_eq!(credentials.username, "prune");
        assert_eq!(credentials.key, "24-reset");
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
                provision_new_service_account(&mut socket).await;
            })
        })
        .await;
        let credentials =
            TrueNasClient::create_api_key(&endpoint, "root", "password", Some("123456"), None)
                .await
                .unwrap();
        assert_eq!(credentials.username, "prune");
        assert_eq!(credentials.key, "24-secret");
    }

    #[test]
    fn certificate_verifier_pins_and_captures_fingerprints() {
        let certificate = CertificateDer::from(vec![1, 2, 3, 4]);
        let fingerprint = certificate_fingerprint(certificate.as_ref());
        let server_name = ServerName::try_from("localhost").unwrap();
        let now = UnixTime::since_unix_epoch(Duration::from_secs(0));
        #[allow(deprecated)]
        let provider = rustls::crypto::ring::default_provider();
        let matching = PinnedVerifier {
            verification: CertificateVerification {
                fingerprint: Some(fingerprint.clone()),
                observed: None,
            },
            algorithms: provider.signature_verification_algorithms,
        };
        assert!(matching
            .verify_server_cert(&certificate, &[], &server_name, &[], now)
            .is_ok());
        let mismatched = PinnedVerifier {
            verification: CertificateVerification {
                fingerprint: Some("00".repeat(32)),
                observed: None,
            },
            algorithms: provider.signature_verification_algorithms,
        };
        assert!(mismatched
            .verify_server_cert(&certificate, &[], &server_name, &[], now)
            .is_err());
        let observed = Arc::new(Mutex::new(None));
        let capturing = PinnedVerifier {
            verification: CertificateVerification {
                fingerprint: None,
                observed: Some(observed.clone()),
            },
            algorithms: provider.signature_verification_algorithms,
        };
        assert!(capturing
            .verify_server_cert(&certificate, &[], &server_name, &[], now)
            .is_ok());
        assert_eq!(observed.lock().unwrap().clone(), Some(fingerprint.clone()));
        assert_eq!(
            normalize_fingerprint(
                &fingerprint
                    .chars()
                    .enumerate()
                    .map(|(index, character)| {
                        if index > 0 && index % 2 == 0 {
                            format!(":{character}")
                        } else {
                            character.to_uppercase().to_string()
                        }
                    })
                    .collect::<String>()
            ),
            fingerprint
        );
    }

    #[test]
    fn pinned_http_client_builds() {
        assert!(http_client(Some(&"ab".repeat(32))).is_ok());
    }

    #[tokio::test]
    async fn call_job_waits_on_the_same_connection() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                read_request(&mut socket).await;
                respond(&mut socket, 1, json!({"response_type":"SUCCESS"})).await;
                let request = read_request(&mut socket).await;
                assert_eq!(request["method"], "docker.update");
                respond(&mut socket, 2, json!(8)).await;
                let first = read_request(&mut socket).await;
                assert_eq!(first["method"], "core.get_jobs");
                respond(&mut socket, 3, json!([{"id":8,"state":"RUNNING"}])).await;
                read_request(&mut socket).await;
                respond(
                    &mut socket,
                    4,
                    json!([{"id":8,"state":"SUCCESS","result":{"pool":"tank"}}]),
                )
                .await;
            })
        })
        .await;
        let client = TrueNasClient::new(&endpoint, "prune", "key", "").unwrap();
        let result = client.call_job("docker.update", json!([])).await.unwrap();
        assert_eq!(result["pool"], "tank");
    }

    #[tokio::test]
    async fn wait_for_job_polls_until_success() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                read_request(&mut socket).await;
                respond(&mut socket, 1, json!({"response_type":"SUCCESS"})).await;
                let first = read_request(&mut socket).await;
                assert_eq!(first["method"], "core.get_jobs");
                respond(
                    &mut socket,
                    3,
                    json!([{"id": 8, "state": "RUNNING", "progress": {"percent": 40}}]),
                )
                .await;
                read_request(&mut socket).await;
                respond(
                    &mut socket,
                    4,
                    json!([{"id": 8, "state": "SUCCESS", "result": true}]),
                )
                .await;
            })
        })
        .await;
        let client = TrueNasClient::new(&endpoint, "prune", "key", "").unwrap();
        assert_eq!(client.wait_for_job(8).await.unwrap(), true);
    }

    #[tokio::test]
    async fn realtime_reads_collection_updates() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                read_request(&mut socket).await;
                respond(&mut socket, 1, json!({"response_type":"SUCCESS"})).await;
                let subscribe = read_request(&mut socket).await;
                assert_eq!(subscribe["method"], "core.subscribe");
                assert_eq!(
                    subscribe["params"][0],
                    "reporting.realtime:{\"interval\":2}"
                );
                respond(&mut socket, 2, json!("subscription-id")).await;
                socket
                    .send(Message::Text(
                        json!({
                            "jsonrpc":"2.0",
                            "method":"collection_update",
                            "params":{
                                "msg":"added",
                                "collection":"reporting.realtime",
                                "fields":{"cpu":{"cpu":{"usage":12.5}}}
                            }
                        })
                        .to_string(),
                    ))
                    .await
                    .unwrap();
            })
        })
        .await;
        let client = TrueNasClient::new(&endpoint, "prune", "key", "").unwrap();
        let metrics = client.realtime().await.unwrap();
        assert_eq!(metrics["cpu"]["cpu"]["usage"], 12.5);
    }

    #[tokio::test]
    async fn api_errors_use_reason_without_traceback_or_parameters() {
        let endpoint = mock_server(|mut socket| {
            Box::pin(async move {
                read_request(&mut socket).await;
                respond(&mut socket, 1, json!({"response_type":"SUCCESS"})).await;
                read_request(&mut socket).await;
                socket
                    .send(Message::Text(
                        json!({
                            "jsonrpc":"2.0",
                            "id":2,
                            "error":{
                                "message":"Invalid params",
                                "data":{
                                    "reason":"username already exists",
                                    "trace":{"locals":{"params":"password-secret"}}
                                }
                            }
                        })
                        .to_string(),
                    ))
                    .await
                    .unwrap();
            })
        })
        .await;
        let client = TrueNasClient::new(&endpoint, "prune", "key", "").unwrap();
        let error = client.call("user.create", json!([])).await.unwrap_err();
        assert_eq!(error.to_string(), "api error: username already exists");
        assert!(!error.to_string().contains("password-secret"));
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
        let error = TrueNasClient::create_api_key(&endpoint, "root", "password", None, None)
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
