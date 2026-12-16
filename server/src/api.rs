use axum::body::Body;
use axum::extract::State;
use axum::http::{header, HeaderValue, Request, StatusCode};
use axum::middleware::{self, Next};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use include_dir::{include_dir, Dir};
use rand::distributions::{Alphanumeric, DistString};
use serde::Deserialize;
use serde_json::{json, Value};
use totp_rs::{Algorithm, Secret, TOTP};
use tower_http::compression::CompressionLayer;
use tower_http::set_header::SetResponseHeaderLayer;
use tower_http::trace::TraceLayer;

use crate::actions::run_action;
use crate::auth::{
    cookie_value, hash_password, issue_session, verify_password, verify_session, verify_totp,
};
use crate::dashboard::dashboard;
use crate::files::{create_directory, download_file, list_files, upload_file};
use crate::notifications::{notification_settings, save_notification_settings, test_notification};
use crate::state::{AppState, StoredSettings};
use crate::truenas::{normalize_fingerprint, valid_fingerprint, ApiKeyCredentials, TrueNasClient};
use crate::updates::check_updates;

static FRONTEND: Dir = include_dir!("$CARGO_MANIFEST_DIR/frontend");

const SESSION_COOKIE: &str = "prune_session";

#[derive(Debug, Deserialize)]
pub struct BootstrapRequest {
    server_address: String,
    username: String,
    password: String,
    api_key: Option<String>,
    otp_token: Option<String>,
    certificate_fingerprint: Option<String>,
    trust_certificate: Option<bool>,
}

#[derive(Debug, Deserialize)]
pub struct CertificateProbeRequest {
    server_address: String,
}

#[derive(Debug, Deserialize)]
pub struct LoginRequest {
    username: String,
    password: String,
    otp_token: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct PasswordRequest {
    current_password: String,
    new_password: String,
}

#[derive(Debug, Deserialize)]
pub struct MfaEnableRequest {
    token: String,
}

#[derive(Debug, Deserialize)]
pub struct ActionRequest {
    target: String,
    action: String,
    #[serde(default)]
    values: Value,
}

pub fn router(state: AppState) -> Router {
    let protected = Router::new()
        .route("/api/dashboard", get(load_dashboard))
        .route("/api/actions", post(action))
        .route("/api/files", get(list_files))
        .route("/api/files/mkdir", post(create_directory))
        .route("/api/files/upload", post(upload_file))
        .route("/api/files/download", get(download_file))
        .route("/api/update-check", get(update_check))
        .route(
            "/api/notifications",
            get(notification_settings).post(save_notification_settings),
        )
        .route("/api/notifications/test", post(test_notification))
        .route("/api/security/password", post(change_password))
        .route("/api/security/mfa/start", post(start_mfa))
        .route("/api/security/mfa/enable", post(enable_mfa))
        .route("/api/security/mfa/disable", post(disable_mfa))
        .route_layer(middleware::from_fn_with_state(state.clone(), require_auth));
    Router::new()
        .route("/api/health", get(health))
        .route("/api/auth/session", get(session_status))
        .route("/api/auth/login", post(login))
        .route("/api/auth/logout", post(logout))
        .route("/api/bootstrap", post(bootstrap))
        .route("/api/bootstrap/certificate", post(probe_certificate))
        .merge(protected)
        .fallback(static_file)
        .with_state(state)
        .layer(CompressionLayer::new())
        .layer(SetResponseHeaderLayer::overriding(
            header::X_CONTENT_TYPE_OPTIONS,
            HeaderValue::from_static("nosniff"),
        ))
        .layer(TraceLayer::new_for_http())
}

async fn health() -> Json<Value> {
    Json(json!({"ok": true, "version": env!("CARGO_PKG_VERSION")}))
}

async fn session_status(
    State(state): State<AppState>,
    headers: axum::http::HeaderMap,
) -> Json<Value> {
    let settings = state.settings.read().await.clone();
    let username = authenticated_user(&settings, &headers);
    Json(json!({
        "configured": settings.configured(),
        "authenticated": username.is_some(),
        "username": username.unwrap_or_default(),
        "mfa_enabled": !settings.totp_secret.is_empty(),
    }))
}

async fn login(State(state): State<AppState>, Json(input): Json<LoginRequest>) -> Response {
    let settings = state.settings.read().await.clone();
    let password_ok = input.username == settings.owner_username
        && verify_password(&settings.owner_password_hash, &input.password);
    let totp_ok = settings.totp_secret.is_empty()
        || verify_totp(
            &settings.totp_secret,
            input.otp_token.as_deref().unwrap_or_default(),
        );
    if !password_ok || !totp_ok {
        return (
            StatusCode::UNAUTHORIZED,
            Json(json!({"ok": false, "error": "invalid credentials"})),
        )
            .into_response();
    }
    session_response(&settings.session_key, &input.username)
}

async fn logout() -> Response {
    let mut response = Json(json!({"ok": true})).into_response();
    response.headers_mut().insert(
        header::SET_COOKIE,
        HeaderValue::from_static("prune_session=; HttpOnly; SameSite=Lax; Path=/; Max-Age=0"),
    );
    response
}

async fn require_auth(
    State(state): State<AppState>,
    request: Request<Body>,
    next: Next,
) -> Response {
    let settings = state.settings.read().await.clone();
    if authenticated_user(&settings, request.headers()).is_some() {
        next.run(request).await
    } else {
        (
            StatusCode::UNAUTHORIZED,
            Json(json!({"error": "authentication required"})),
        )
            .into_response()
    }
}

async fn load_dashboard(State(state): State<AppState>) -> Json<Value> {
    Json(dashboard(&state).await)
}

fn insecure_transport_explicit(address: &str) -> bool {
    address.starts_with("http://") || address.starts_with("ws://")
}

async fn probe_certificate(
    State(state): State<AppState>,
    Json(input): Json<CertificateProbeRequest>,
) -> Response {
    if state.settings.read().await.configured() {
        return (
            StatusCode::FORBIDDEN,
            Json(json!({"ok": false, "error": "Prune is already configured"})),
        )
            .into_response();
    }
    if !state.config.dev_mode && insecure_transport_explicit(&input.server_address) {
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({"ok": false, "error": "use the TrueNAS HTTPS address"})),
        )
            .into_response();
    }
    match TrueNasClient::probe_certificate(&input.server_address).await {
        Ok(probe) => Json(json!({
            "ok": true,
            "fingerprint": probe.fingerprint,
            "requires_trust": probe.requires_trust,
        }))
        .into_response(),
        Err(error) => (
            StatusCode::BAD_GATEWAY,
            Json(json!({"ok": false, "error": error.to_string()})),
        )
            .into_response(),
    }
}

async fn bootstrap(State(state): State<AppState>, Json(input): Json<BootstrapRequest>) -> Response {
    if state.settings.read().await.configured() {
        return (
            StatusCode::FORBIDDEN,
            Json(json!({"ok": false, "error": "Prune is already configured"})),
        )
            .into_response();
    }
    let certificate_fingerprint = input
        .certificate_fingerprint
        .as_deref()
        .map(normalize_fingerprint)
        .unwrap_or_default();
    if !certificate_fingerprint.is_empty() {
        if input.trust_certificate != Some(true) {
            return (
                StatusCode::BAD_REQUEST,
                Json(json!({"ok": false, "error": "confirm the certificate before trusting it"})),
            )
                .into_response();
        }
        if !valid_fingerprint(&certificate_fingerprint) {
            return (
                StatusCode::BAD_REQUEST,
                Json(json!({"ok": false, "error": "the certificate fingerprint is invalid"})),
            )
                .into_response();
        }
    }
    if !state.config.dev_mode && insecure_transport_explicit(&input.server_address) {
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({"ok": false, "error": "use the TrueNAS HTTPS address"})),
        )
            .into_response();
    }
    let credentials = if let Some(api_key) = input.api_key.filter(|value| !value.is_empty()) {
        ApiKeyCredentials {
            username: input.username.clone(),
            key: api_key,
        }
    } else {
        match TrueNasClient::create_api_key(
            &input.server_address,
            &input.username,
            &input.password,
            input.otp_token.as_deref(),
            pinned_bootstrap_fingerprint(&certificate_fingerprint),
        )
        .await
        {
            Ok(credentials) => credentials,
            Err(error) => {
                return (
                    StatusCode::BAD_GATEWAY,
                    Json(json!({"ok": false, "error": error.to_string()})),
                )
                    .into_response()
            }
        }
    };
    let client = match TrueNasClient::new(
        &input.server_address,
        &credentials.username,
        &credentials.key,
        &certificate_fingerprint,
    ) {
        Ok(client) => client,
        Err(error) => {
            return (
                StatusCode::BAD_REQUEST,
                Json(json!({"ok": false, "error": error.to_string()})),
            )
                .into_response()
        }
    };
    if let Err(error) = client.call("system.info", json!([])).await {
        return (
            StatusCode::BAD_GATEWAY,
            Json(json!({"ok": false, "error": error.to_string()})),
        )
            .into_response();
    }
    let password_hash = match hash_password(&input.password) {
        Ok(hash) => hash,
        Err(error) => {
            return (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({"ok": false, "error": error.to_string()})),
            )
                .into_response()
        }
    };
    let current = state.settings.read().await.clone();
    let next = StoredSettings {
        server_address: input.server_address,
        api_key: credentials.key,
        api_username: credentials.username,
        certificate_fingerprint,
        owner_username: input.username.clone(),
        owner_password_hash: password_hash,
        session_key: if current.session_key.is_empty() {
            state.config.session_key.clone()
        } else {
            current.session_key
        },
        ..current
    };
    if let Err(error) = state.save_settings(next.clone()).await {
        return (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({"ok": false, "error": error.to_string()})),
        )
            .into_response();
    }
    session_response(&next.session_key, &input.username)
}

async fn action(State(state): State<AppState>, Json(input): Json<ActionRequest>) -> Json<Value> {
    let (success, message) = run_action(&state, &input.target, &input.action, input.values).await;
    Json(json!({"success": success, "message": message}))
}

async fn change_password(
    State(state): State<AppState>,
    Json(input): Json<PasswordRequest>,
) -> Response {
    if input.new_password.len() < 8 {
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({"ok": false, "error": "use at least 8 characters"})),
        )
            .into_response();
    }
    let mut settings = state.settings.read().await.clone();
    if !verify_password(&settings.owner_password_hash, &input.current_password) {
        return (
            StatusCode::UNAUTHORIZED,
            Json(json!({"ok": false, "error": "current password is incorrect"})),
        )
            .into_response();
    }
    let hash = match hash_password(&input.new_password) {
        Ok(hash) => hash,
        Err(error) => {
            return (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({"ok": false, "error": error.to_string()})),
            )
                .into_response()
        }
    };
    settings.owner_password_hash = hash;
    settings.session_key = Alphanumeric.sample_string(&mut rand::thread_rng(), 64);
    match state.save_settings(settings.clone()).await {
        Ok(_) => {
            let token = issue_session(&settings.owner_username, &settings.session_key);
            let mut response = Json(json!({"ok": true})).into_response();
            if let Ok(cookie) = HeaderValue::from_str(&format!(
                "{SESSION_COOKIE}={token}; HttpOnly; SameSite=Strict; Path=/; Max-Age=604800"
            )) {
                response.headers_mut().insert(header::SET_COOKIE, cookie);
            }
            response
        }
        Err(error) => (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({"ok": false, "error": error.to_string()})),
        )
            .into_response(),
    }
}

async fn start_mfa(State(state): State<AppState>) -> Json<Value> {
    let secret = Secret::generate_secret().to_encoded().to_string();
    *state.pending_totp_secret.write().await = secret.clone();
    let username = state.settings.read().await.owner_username.clone();
    let bytes = Secret::Encoded(secret.clone())
        .to_bytes()
        .unwrap_or_default();
    let url = TOTP::new(
        Algorithm::SHA1,
        6,
        1,
        30,
        bytes,
        Some("Prune".into()),
        username,
    )
    .map(|totp| totp.get_url())
    .unwrap_or_default();
    Json(json!({"ok": true, "secret": secret, "otpauth_url": url}))
}

async fn enable_mfa(
    State(state): State<AppState>,
    Json(input): Json<MfaEnableRequest>,
) -> Response {
    let secret = state.pending_totp_secret.read().await.clone();
    if secret.is_empty() {
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({"ok": false, "error": "start MFA setup first"})),
        )
            .into_response();
    }
    if !verify_totp(&secret, &input.token) {
        return (
            StatusCode::UNAUTHORIZED,
            Json(json!({"ok": false, "error": "the code is incorrect"})),
        )
            .into_response();
    }
    let mut settings = state.settings.read().await.clone();
    settings.totp_secret = secret;
    match state.save_settings(settings).await {
        Ok(_) => {
            *state.pending_totp_secret.write().await = String::new();
            Json(json!({"ok": true})).into_response()
        }
        Err(error) => (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({"ok": false, "error": error.to_string()})),
        )
            .into_response(),
    }
}

async fn disable_mfa(State(state): State<AppState>) -> Response {
    let mut settings = state.settings.read().await.clone();
    settings.totp_secret.clear();
    match state.save_settings(settings).await {
        Ok(_) => Json(json!({"ok": true})).into_response(),
        Err(error) => (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({"ok": false, "error": error.to_string()})),
        )
            .into_response(),
    }
}

async fn update_check() -> Json<Value> {
    Json(check_updates().await)
}

fn authenticated_user(
    settings: &StoredSettings,
    headers: &axum::http::HeaderMap,
) -> Option<String> {
    if settings.configured() && !settings.session_key.is_empty() {
        cookie_value(headers, SESSION_COOKIE)
            .and_then(|token| verify_session(&token, &settings.session_key))
            .filter(|user| user == &settings.owner_username)
    } else {
        None
    }
}

fn pinned_bootstrap_fingerprint(fingerprint: &str) -> Option<&str> {
    if fingerprint.is_empty() {
        None
    } else {
        Some(fingerprint)
    }
}

fn session_response(session_key: &str, username: &str) -> Response {
    let token = issue_session(username, session_key);
    let mut response = Json(json!({"ok": true})).into_response();
    if let Ok(cookie) = HeaderValue::from_str(&format!(
        "{SESSION_COOKIE}={token}; HttpOnly; SameSite=Lax; Path=/; Max-Age=604800"
    )) {
        response.headers_mut().insert(header::SET_COOKIE, cookie);
    }
    response
}

async fn static_file(uri: axum::http::Uri) -> Response {
    let raw_path = uri.path().trim_start_matches('/');
    let path = if raw_path.is_empty() {
        "index.html"
    } else {
        raw_path
    };
    let file = FRONTEND
        .get_file(path)
        .or_else(|| FRONTEND.get_file("index.html"));
    let Some(file) = file else {
        return StatusCode::NOT_FOUND.into_response();
    };
    let mime = mime_guess::from_path(path).first_or_octet_stream();
    Response::builder()
        .status(StatusCode::OK)
        .header(header::CONTENT_TYPE, mime.as_ref())
        .body(Body::from(file.contents()))
        .unwrap_or_else(|_| StatusCode::INTERNAL_SERVER_ERROR.into_response())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::config::Config;
    use futures::{SinkExt, StreamExt};
    use tempfile::TempDir;
    use tokio::net::TcpStream;
    use tokio_tungstenite::accept_async;
    use tokio_tungstenite::tungstenite::Message;
    use tokio_tungstenite::WebSocketStream;
    use tower::ServiceExt;

    async fn state() -> (AppState, TempDir) {
        let dir = tempfile::tempdir().unwrap();
        let config = Config {
            host: "127.0.0.1".parse().unwrap(),
            port: 0,
            data_dir: dir.path().to_string_lossy().into_owned(),
            session_key: "test-session-key".into(),
            dev_mode: true,
        };
        (AppState::new(config).await.unwrap(), dir)
    }

    async fn response_body(response: Response) -> Value {
        let bytes = axum::body::to_bytes(response.into_body(), usize::MAX)
            .await
            .unwrap();
        serde_json::from_slice(&bytes).unwrap_or(Value::Null)
    }

    #[tokio::test]
    async fn dashboard_requires_authentication() {
        let (state, _dir) = state().await;
        let response = router(state)
            .oneshot(
                Request::builder()
                    .uri("/api/dashboard")
                    .body(Body::empty())
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
    }

    #[tokio::test]
    async fn login_rejects_bad_credentials() {
        let (state, _dir) = state().await;
        let response = router(state)
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/api/auth/login")
                    .header(header::CONTENT_TYPE, "application/json")
                    .body(Body::from(r#"{"username":"owner","password":"wrong"}"#))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
    }

    async fn authenticated_state() -> (AppState, TempDir, String) {
        let (state, dir) = state().await;
        let settings = StoredSettings {
            server_address: "ws://nas".into(),
            api_key: "1-key".into(),
            owner_username: "owner".into(),
            owner_password_hash: hash_password("old-password").unwrap(),
            session_key: "test-session-key".into(),
            ..StoredSettings::default()
        };
        state.save_settings(settings).await.unwrap();
        let token = issue_session("owner", "test-session-key");
        (state, dir, format!("{SESSION_COOKIE}={token}"))
    }

    fn post_json(uri: &str, payload: Value, cookie: &str) -> Request<Body> {
        Request::builder()
            .method("POST")
            .uri(uri)
            .header(header::CONTENT_TYPE, "application/json")
            .header(header::COOKIE, cookie)
            .body(Body::from(payload.to_string()))
            .unwrap()
    }

    #[tokio::test]
    async fn password_change_validates_current_password() {
        let (state, _dir, cookie) = authenticated_state().await;
        let short = router(state.clone())
            .oneshot(post_json(
                "/api/security/password",
                json!({"current_password":"old-password","new_password":"short"}),
                &cookie,
            ))
            .await
            .unwrap();
        assert_eq!(short.status(), StatusCode::BAD_REQUEST);
        let wrong = router(state.clone())
            .oneshot(post_json(
                "/api/security/password",
                json!({"current_password":"wrong","new_password":"new-password"}),
                &cookie,
            ))
            .await
            .unwrap();
        assert_eq!(wrong.status(), StatusCode::UNAUTHORIZED);
        let changed = router(state.clone())
            .oneshot(post_json(
                "/api/security/password",
                json!({"current_password":"old-password","new_password":"new-password"}),
                &cookie,
            ))
            .await
            .unwrap();
        assert_eq!(changed.status(), StatusCode::OK);
        assert!(changed
            .headers()
            .get(header::SET_COOKIE)
            .unwrap()
            .to_str()
            .unwrap()
            .starts_with(&format!("{SESSION_COOKIE}=")));
        assert!(verify_password(
            &state.settings.read().await.owner_password_hash,
            "new-password"
        ));
        let old_session = router(state.clone())
            .oneshot(
                Request::builder()
                    .uri("/api/dashboard")
                    .header(header::COOKIE, &cookie)
                    .body(Body::empty())
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(old_session.status(), StatusCode::UNAUTHORIZED);
    }

    #[tokio::test]
    async fn mfa_setup_requires_a_valid_token() {
        let (state, _dir, cookie) = authenticated_state().await;
        let started = router(state.clone())
            .oneshot(post_json("/api/security/mfa/start", json!({}), &cookie))
            .await
            .unwrap();
        assert_eq!(started.status(), StatusCode::OK);
        let body = response_body(started).await;
        let secret = body["secret"].as_str().unwrap().to_string();
        assert!(body["otpauth_url"]
            .as_str()
            .unwrap()
            .starts_with("otpauth://"));

        let wrong = router(state.clone())
            .oneshot(post_json(
                "/api/security/mfa/enable",
                json!({"token":"000000"}),
                &cookie,
            ))
            .await
            .unwrap();
        assert_eq!(wrong.status(), StatusCode::UNAUTHORIZED);

        let bytes = Secret::Encoded(secret.clone()).to_bytes().unwrap();
        let token = TOTP::new(
            Algorithm::SHA1,
            6,
            1,
            30,
            bytes,
            Some("Prune".into()),
            "owner".into(),
        )
        .unwrap()
        .generate_current()
        .unwrap();
        let enabled = router(state.clone())
            .oneshot(post_json(
                "/api/security/mfa/enable",
                json!({"token":token}),
                &cookie,
            ))
            .await
            .unwrap();
        assert_eq!(enabled.status(), StatusCode::OK);
        assert_eq!(state.settings.read().await.totp_secret, secret);

        let disabled = router(state.clone())
            .oneshot(post_json("/api/security/mfa/disable", json!({}), &cookie))
            .await
            .unwrap();
        assert_eq!(disabled.status(), StatusCode::OK);
        assert!(state.settings.read().await.totp_secret.is_empty());
    }

    #[tokio::test]
    async fn certificate_probe_reports_plain_websocket_as_trusted_transport() {
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        tokio::spawn(async move {
            let (stream, _) = listener.accept().await.unwrap();
            let _socket = accept_async(stream).await.unwrap();
        });
        let (state, _dir) = state().await;
        let response = router(state)
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/api/bootstrap/certificate")
                    .header(header::CONTENT_TYPE, "application/json")
                    .body(Body::from(
                        json!({"server_address": format!("ws://{address}")}).to_string(),
                    ))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(response.status(), StatusCode::OK);
        let body = response_body(response).await;
        assert_eq!(body["requires_trust"], false);
    }

    #[tokio::test]
    async fn bootstrap_requires_certificate_confirmation() {
        let (state, _dir) = state().await;
        let response = router(state)
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/api/bootstrap")
                    .header(header::CONTENT_TYPE, "application/json")
                    .body(Body::from(
                        json!({
                            "server_address": "wss://nas",
                            "username": "owner",
                            "password": "correct horse",
                            "api_key": "1-key",
                            "certificate_fingerprint": "ab".repeat(32)
                        })
                        .to_string(),
                    ))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(response.status(), StatusCode::BAD_REQUEST);
    }

    #[tokio::test]
    async fn bootstrap_with_manual_key_creates_a_session() {
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        tokio::spawn(async move {
            let (stream, _) = listener.accept().await.unwrap();
            let mut socket = accept_async(stream).await.unwrap();
            for id in [1, 2] {
                let frame = socket.next().await.unwrap().unwrap();
                let Message::Text(text) = frame else {
                    panic!("expected text")
                };
                let request: Value = serde_json::from_str(&text).unwrap();
                if request["method"] == "auth.login_ex" {
                    socket
                        .send(Message::Text(
                            json!({"jsonrpc":"2.0","id":id,"result":{"response_type":"SUCCESS"}})
                                .to_string(),
                        ))
                        .await
                        .unwrap();
                } else {
                    socket
                        .send(Message::Text(
                            json!({"jsonrpc":"2.0","id":id,"result":{"hostname":"nas"}})
                                .to_string(),
                        ))
                        .await
                        .unwrap();
                }
            }
        });
        let (state, _dir) = state().await;
        let payload = json!({
            "server_address": format!("ws://{address}"),
            "username": "owner",
            "password": "correct horse",
            "api_key": "1-key",
            "certificate_fingerprint": "AB".repeat(32),
            "trust_certificate": true
        });
        let response = router(state.clone())
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/api/bootstrap")
                    .header(header::CONTENT_TYPE, "application/json")
                    .body(Body::from(payload.to_string()))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(response.status(), StatusCode::OK);
        let cookie = response
            .headers()
            .get(header::SET_COOKIE)
            .unwrap()
            .to_str()
            .unwrap()
            .to_string();
        assert!(cookie.contains(SESSION_COOKIE));
        assert!(state.settings.read().await.configured());
        assert_eq!(state.settings.read().await.api_username, "owner");
        assert_eq!(
            state.settings.read().await.certificate_fingerprint,
            "ab".repeat(32)
        );

        let auth_cookie = cookie.split(';').next().unwrap();
        let response = router(state)
            .oneshot(
                Request::builder()
                    .uri("/api/auth/session")
                    .header(header::COOKIE, auth_cookie)
                    .body(Body::empty())
                    .unwrap(),
            )
            .await
            .unwrap();
        let body = response_body(response).await;
        assert_eq!(body["authenticated"], true);
        assert_eq!(body["username"], "owner");
    }

    type TestSocket = WebSocketStream<TcpStream>;

    async fn read_rpc(socket: &mut TestSocket) -> Value {
        loop {
            let frame = socket.next().await.unwrap().unwrap();
            if let Message::Text(text) = frame {
                return serde_json::from_str(&text).unwrap();
            }
        }
    }

    async fn respond_rpc(socket: &mut TestSocket, id: i64, result: Value) {
        socket
            .send(Message::Text(
                json!({"jsonrpc":"2.0","id":id,"result":result}).to_string(),
            ))
            .await
            .unwrap();
    }

    #[tokio::test]
    async fn bootstrap_provisions_a_dedicated_service_account() {
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        tokio::spawn(async move {
            let (stream, _) = listener.accept().await.unwrap();
            let mut socket = accept_async(stream).await.unwrap();
            let auth = read_rpc(&mut socket).await;
            assert_eq!(auth["params"][0]["mechanism"], "PASSWORD_PLAIN");
            respond_rpc(
                &mut socket,
                auth["id"].as_i64().unwrap(),
                json!({"response_type":"SUCCESS"}),
            )
            .await;
            loop {
                let request = read_rpc(&mut socket).await;
                let id = request["id"].as_i64().unwrap();
                match request["method"].as_str().unwrap() {
                    "group.query" => {
                        respond_rpc(&mut socket, id, json!([{"id":40}])).await;
                    }
                    "user.query" => respond_rpc(&mut socket, id, json!([])).await,
                    "user.create" => {
                        assert_eq!(request["params"][0]["username"], "prune");
                        assert_eq!(request["params"][0]["groups"], json!([40]));
                        respond_rpc(&mut socket, id, json!({"id":72})).await;
                    }
                    "api_key.query" => respond_rpc(&mut socket, id, json!([])).await,
                    "api_key.create" => {
                        assert_eq!(request["params"][0]["username"], "prune");
                        assert_eq!(request["params"][0]["name"], "Prune service");
                        respond_rpc(&mut socket, id, json!({"id":24,"key":"24-secret"})).await;
                        break;
                    }
                    method => panic!("unexpected bootstrap method {method}"),
                }
            }

            let (stream, _) = listener.accept().await.unwrap();
            let mut socket = accept_async(stream).await.unwrap();
            let auth = read_rpc(&mut socket).await;
            assert_eq!(auth["params"][0]["mechanism"], "API_KEY_PLAIN");
            assert_eq!(auth["params"][0]["username"], "prune");
            assert_eq!(auth["params"][0]["api_key"], "24-secret");
            respond_rpc(
                &mut socket,
                auth["id"].as_i64().unwrap(),
                json!({"response_type":"SUCCESS"}),
            )
            .await;
            let info = read_rpc(&mut socket).await;
            assert_eq!(info["method"], "system.info");
            respond_rpc(
                &mut socket,
                info["id"].as_i64().unwrap(),
                json!({"hostname":"nas"}),
            )
            .await;
        });
        let (state, _dir) = state().await;
        let payload = json!({
            "server_address": format!("ws://{address}"),
            "username": "owner",
            "password": "correct horse"
        });
        let response = router(state.clone())
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/api/bootstrap")
                    .header(header::CONTENT_TYPE, "application/json")
                    .body(Body::from(payload.to_string()))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(response.status(), StatusCode::OK);
        let settings = state.settings.read().await;
        assert_eq!(settings.owner_username, "owner");
        assert_eq!(settings.api_username, "prune");
        assert_eq!(settings.api_key, "24-secret");
    }
}
