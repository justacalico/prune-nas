use axum::extract::State;
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::Json;
use serde::Deserialize;
use serde_json::{json, Value};
use tokio::time::Duration;

use crate::state::AppState;
use crate::truenas::TrueNasClient;

#[derive(Debug, Deserialize)]
pub struct NotificationSettingsRequest {
    email_recipient: String,
    webhook_url: String,
}

#[derive(Debug, Deserialize)]
pub struct NotificationTestRequest {
    kind: String,
}

pub async fn notification_settings(State(state): State<AppState>) -> Json<Value> {
    let settings = state.settings.read().await.clone();
    Json(json!({
        "email_recipient": settings.email_recipient,
        "webhook_url": settings.webhook_url,
    }))
}

pub async fn save_notification_settings(
    State(state): State<AppState>,
    Json(input): Json<NotificationSettingsRequest>,
) -> Response {
    if !input.webhook_url.is_empty() && !valid_webhook_url(&input.webhook_url) {
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({"ok": false, "error": "use an http or https webhook URL"})),
        )
            .into_response();
    }
    let mut settings = state.settings.read().await.clone();
    settings.email_recipient = input.email_recipient.trim().to_string();
    settings.webhook_url = input.webhook_url.trim().to_string();
    match state.save_settings(settings).await {
        Ok(_) => Json(json!({"ok": true})).into_response(),
        Err(error) => (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({"ok": false, "error": error.to_string()})),
        )
            .into_response(),
    }
}

pub async fn test_notification(
    State(state): State<AppState>,
    Json(input): Json<NotificationTestRequest>,
) -> Response {
    let settings = state.settings.read().await.clone();
    let result = match input.kind.as_str() {
        "email" => send_test_email(&state, &settings.email_recipient).await,
        "webhook" => {
            send_webhook(
                &settings.webhook_url,
                json!({
                    "source": "prune",
                    "type": "test",
                    "title": "Prune test notification",
                    "detail": "Notifications are configured correctly."
                }),
            )
            .await
        }
        _ => Err("unknown notification type".into()),
    };
    match result {
        Ok(_) => Json(json!({"ok": true})).into_response(),
        Err(error) => (
            StatusCode::BAD_GATEWAY,
            Json(json!({"ok": false, "error": error})),
        )
            .into_response(),
    }
}

async fn send_test_email(state: &AppState, recipient: &str) -> Result<(), String> {
    if recipient.trim().is_empty() {
        return Err("add an email recipient first".into());
    }
    let settings = state.settings.read().await.clone();
    let client = TrueNasClient::new(
        &settings.server_address,
        settings.truenas_username(),
        &settings.api_key,
        &settings.certificate_fingerprint,
    )
    .map_err(|error| error.to_string())?;
    client
        .call(
            "mail.send",
            json!([{
                "subject": "Prune test notification",
                "text": "Notifications are configured correctly.",
                "to": [recipient.trim()],
                "queue": false
            }]),
        )
        .await
        .map(|_| ())
        .map_err(|error| error.to_string())
}

pub async fn send_webhook(url: &str, payload: Value) -> Result<(), String> {
    if url.trim().is_empty() {
        return Err("add a webhook URL first".into());
    }
    if !valid_webhook_url(url) {
        return Err("use an http or https webhook URL".into());
    }
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(10))
        .user_agent(concat!("prune/", env!("CARGO_PKG_VERSION")))
        .build()
        .map_err(|error| error.to_string())?;
    let response = client
        .post(url)
        .json(&payload)
        .send()
        .await
        .map_err(|error| error.to_string())?;
    if response.status().is_success() {
        Ok(())
    } else {
        Err(format!("webhook returned {}", response.status()))
    }
}

fn valid_webhook_url(url: &str) -> bool {
    reqwest::Url::parse(url)
        .map(|parsed| matches!(parsed.scheme(), "http" | "https"))
        .unwrap_or(false)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn webhook_urls_must_use_http() {
        assert!(valid_webhook_url("https://example.com/hook"));
        assert!(valid_webhook_url("http://nas.local/hook"));
        assert!(!valid_webhook_url("ftp://example.com/hook"));
        assert!(!valid_webhook_url("not a url"));
    }

    #[tokio::test]
    async fn webhook_posts_json_payload() {
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        let received = tokio::spawn(async move {
            use tokio::io::{AsyncReadExt, AsyncWriteExt};
            let (mut stream, _) = listener.accept().await.unwrap();
            let mut buffer = Vec::new();
            let mut chunk = [0_u8; 4096];
            let mut body_start = 0;
            let mut length = 0;
            loop {
                let read = stream.read(&mut chunk).await.unwrap();
                if read == 0 {
                    break;
                }
                buffer.extend_from_slice(&chunk[..read]);
                if body_start == 0 {
                    if let Some(position) = buffer.windows(4).position(|part| part == b"\r\n\r\n") {
                        body_start = position + 4;
                        let headers = String::from_utf8_lossy(&buffer[..position]);
                        length = headers
                            .lines()
                            .find_map(|line| line.strip_prefix("content-length: "))
                            .and_then(|value| value.trim().parse::<usize>().ok())
                            .unwrap_or(0);
                    }
                }
                if body_start > 0 && buffer.len() >= body_start + length {
                    break;
                }
            }
            stream
                .write_all(b"HTTP/1.1 204 No Content\r\ncontent-length: 0\r\n\r\n")
                .await
                .unwrap();
            String::from_utf8_lossy(&buffer).into_owned()
        });
        send_webhook(&format!("http://{address}/hook"), json!({"title":"test"}))
            .await
            .unwrap();
        let request = received.await.unwrap();
        assert!(request.starts_with("POST /hook"));
        assert!(request.contains("application/json"));
        assert!(request.contains("\"title\":\"test\""));
    }
}
