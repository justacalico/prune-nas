use axum::body::Body;
use axum::extract::{Query, State};
use axum::http::{header, HeaderValue, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use include_dir::{include_dir, Dir};
use serde::Deserialize;
use serde_json::{json, Value};
use tower_http::compression::CompressionLayer;
use tower_http::set_header::SetResponseHeaderLayer;
use tower_http::trace::TraceLayer;

use crate::actions::run_action;
use crate::dashboard::dashboard;
use crate::state::{AppState, StoredSettings};
use crate::truenas::TrueNasClient;
use crate::updates::check_updates;

static FRONTEND: Dir = include_dir!("$CARGO_MANIFEST_DIR/frontend");

#[derive(Debug, Deserialize)]
pub struct BootstrapRequest {
    server_address: String,
    username: String,
    password: String,
    api_key: Option<String>,
    otp_token: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct ActionRequest {
    target: String,
    action: String,
    #[serde(default)]
    values: Value,
}

#[derive(Debug, Deserialize)]
pub struct FileQuery {
    path: Option<String>,
}

pub fn router(state: AppState) -> Router {
    Router::new()
        .route("/api/health", get(health))
        .route("/api/dashboard", get(load_dashboard))
        .route("/api/bootstrap", post(bootstrap))
        .route("/api/actions", post(action))
        .route("/api/files", get(files))
        .route("/api/update-check", get(update_check))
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

async fn load_dashboard(State(state): State<AppState>) -> Json<Value> {
    Json(dashboard(&state).await)
}

async fn bootstrap(State(state): State<AppState>, Json(input): Json<BootstrapRequest>) -> Response {
    let api_key = if let Some(api_key) = input.api_key.filter(|value| !value.is_empty()) {
        api_key
    } else {
        match TrueNasClient::create_api_key(
            &input.server_address,
            &input.username,
            &input.password,
            input.otp_token.as_deref(),
        )
        .await
        {
            Ok(api_key) => api_key,
            Err(error) => {
                return (
                    StatusCode::BAD_GATEWAY,
                    Json(json!({"ok": false, "error": error.to_string()})),
                )
                    .into_response()
            }
        }
    };
    let next = StoredSettings {
        server_address: input.server_address,
        api_key,
        owner_username: input.username,
        ..state.settings.read().await.clone()
    };
    if let Err(error) = state.save_settings(next).await {
        return (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({"ok": false, "error": error.to_string()})),
        )
            .into_response();
    }
    Json(json!({"ok": true})).into_response()
}

async fn action(State(state): State<AppState>, Json(input): Json<ActionRequest>) -> Json<Value> {
    let (success, message) = run_action(&state, &input.target, &input.action, input.values).await;
    Json(json!({"success": success, "message": message}))
}

async fn files(State(state): State<AppState>, Query(query): Query<FileQuery>) -> Response {
    let settings = state.settings.read().await.clone();
    let client = match TrueNasClient::new(
        &settings.server_address,
        &settings.owner_username,
        &settings.api_key,
    ) {
        Ok(client) => client,
        Err(error) => {
            return (
                StatusCode::BAD_REQUEST,
                Json(json!({"error": error.to_string()})),
            )
                .into_response()
        }
    };
    let path = query.path.unwrap_or_else(|| "/mnt".into());
    match client
        .call(
            "filesystem.listdir",
            json!([path, [], {"limit": 1000, "order_by": ["name"]}]),
        )
        .await
    {
        Ok(files) => Json(files).into_response(),
        Err(error) => (
            StatusCode::BAD_GATEWAY,
            Json(json!({"error": error.to_string()})),
        )
            .into_response(),
    }
}

async fn update_check() -> Json<Value> {
    Json(check_updates().await)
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
