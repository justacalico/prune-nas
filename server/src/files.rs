use axum::body::Body;
use axum::extract::{Multipart, Query, State};
use axum::http::{header, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::Json;
use chrono::{DateTime, Utc};
use futures::StreamExt;
use percent_encoding::{utf8_percent_encode, NON_ALPHANUMERIC};
use serde::Deserialize;
use serde_json::{json, Value};
use std::path::PathBuf;
use tokio::io::AsyncWriteExt;

use crate::state::AppState;
use crate::truenas::{join_remote_path, TrueNasClient, TrueNasError};

#[derive(Debug, Deserialize)]
pub struct FileQuery {
    pub path: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct DirectoryRequest {
    path: String,
}

pub async fn list_files(State(state): State<AppState>, Query(query): Query<FileQuery>) -> Response {
    let client = match client(&state).await {
        Ok(client) => client,
        Err(error) => return error_response(StatusCode::BAD_REQUEST, error),
    };
    let path = query.path.unwrap_or_else(|| "/mnt".into());
    match client
        .call(
            "filesystem.listdir",
            json!([path, [], {"limit": 1000, "order_by": ["name"]}]),
        )
        .await
    {
        Ok(files) => {
            let entries = files
                .as_array()
                .cloned()
                .unwrap_or_default()
                .iter()
                .map(normalize_file_entry)
                .collect::<Vec<_>>();
            Json(json!(entries)).into_response()
        }
        Err(error) => error_response(StatusCode::BAD_GATEWAY, error),
    }
}

pub async fn create_directory(
    State(state): State<AppState>,
    Json(input): Json<DirectoryRequest>,
) -> Response {
    if !input.path.starts_with('/') || input.path.contains("..") {
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({"error": "use an absolute path without parent traversal"})),
        )
            .into_response();
    }
    let client = match client(&state).await {
        Ok(client) => client,
        Err(error) => return error_response(StatusCode::BAD_REQUEST, error),
    };
    match client
        .call(
            "filesystem.mkdir",
            json!([{"path": input.path, "options": {"mode": "755", "raise_chmod_error": true}}]),
        )
        .await
    {
        Ok(entry) => Json(normalize_file_entry(&entry)).into_response(),
        Err(error) => error_response(StatusCode::BAD_GATEWAY, error),
    }
}

pub async fn upload_file(State(state): State<AppState>, mut multipart: Multipart) -> Response {
    let mut directory = "/mnt".to_string();
    let mut filename = String::new();
    let mut local_path: Option<PathBuf> = None;
    loop {
        let field = match multipart.next_field().await {
            Ok(Some(field)) => field,
            Ok(None) => break,
            Err(error) => {
                return (
                    StatusCode::BAD_REQUEST,
                    Json(json!({"error": error.to_string()})),
                )
                    .into_response()
            }
        };
        match field.name() {
            Some("path") => {
                directory = field.text().await.unwrap_or_else(|_| "/mnt".into());
            }
            Some("file") => {
                filename = field
                    .file_name()
                    .map(str::to_string)
                    .unwrap_or_else(|| "upload.bin".into());
                let path = PathBuf::from(&state.config.data_dir)
                    .join(format!("upload-{}", uuid::Uuid::new_v4()));
                let mut output = match tokio::fs::File::create(&path).await {
                    Ok(output) => output,
                    Err(error) => {
                        return (
                            StatusCode::INTERNAL_SERVER_ERROR,
                            Json(json!({"error": error.to_string()})),
                        )
                            .into_response()
                    }
                };
                let mut field = field;
                loop {
                    match field.chunk().await {
                        Ok(Some(chunk)) => {
                            if let Err(error) = output.write_all(&chunk).await {
                                let _ = tokio::fs::remove_file(&path).await;
                                return (
                                    StatusCode::INTERNAL_SERVER_ERROR,
                                    Json(json!({"error": error.to_string()})),
                                )
                                    .into_response();
                            }
                        }
                        Ok(None) => break,
                        Err(error) => {
                            let _ = tokio::fs::remove_file(&path).await;
                            return (
                                StatusCode::BAD_REQUEST,
                                Json(json!({"error": error.to_string()})),
                            )
                                .into_response();
                        }
                    }
                }
                local_path = Some(path);
            }
            _ => {}
        }
    }
    let Some(path) = local_path.filter(|_| !filename.is_empty()) else {
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({"error": "choose a file"})),
        )
            .into_response();
    };
    let size = tokio::fs::metadata(&path)
        .await
        .map(|metadata| metadata.len())
        .unwrap_or(0);
    if size == 0 {
        let _ = tokio::fs::remove_file(&path).await;
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({"error": "choose a non-empty file"})),
        )
            .into_response();
    }
    let client = match client(&state).await {
        Ok(client) => client,
        Err(error) => {
            let _ = tokio::fs::remove_file(&path).await;
            return error_response(StatusCode::BAD_REQUEST, error);
        }
    };
    let result = client.upload_file(&directory, &filename, &path).await;
    let _ = tokio::fs::remove_file(&path).await;
    match result {
        Ok(result) => Json(json!({"ok": true, "result": result})).into_response(),
        Err(error) => error_response(StatusCode::BAD_GATEWAY, error),
    }
}

pub async fn download_file(
    State(state): State<AppState>,
    Query(query): Query<FileQuery>,
) -> Response {
    let Some(path) = query.path.filter(|path| path.starts_with('/')) else {
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({"error": "a file path is required"})),
        )
            .into_response();
    };
    let filename = path.rsplit('/').next().unwrap_or("download");
    let client = match client(&state).await {
        Ok(client) => client,
        Err(error) => return error_response(StatusCode::BAD_REQUEST, error),
    };
    let location = match client.download_location(&path, filename).await {
        Ok(location) => location,
        Err(error) => return error_response(StatusCode::BAD_GATEWAY, error),
    };
    let upstream =
        match client.download_content(&location).await {
            Ok(response) if response.status().is_success() => response,
            Ok(response) => return (
                StatusCode::BAD_GATEWAY,
                Json(
                    json!({"error": format!("TrueNAS download failed with {}", response.status())}),
                ),
            )
                .into_response(),
            Err(error) => {
                return (
                    StatusCode::BAD_GATEWAY,
                    Json(json!({"error": error.to_string()})),
                )
                    .into_response()
            }
        };
    let mut response = Response::builder()
        .status(StatusCode::OK)
        .header(
            header::CONTENT_TYPE,
            mime_guess::from_path(filename)
                .first_or_octet_stream()
                .as_ref(),
        )
        .header(header::CONTENT_DISPOSITION, content_disposition(filename));
    if let Some(length) = upstream.content_length() {
        response = response.header(header::CONTENT_LENGTH, length);
    }
    response
        .body(Body::from_stream(upstream.bytes_stream()))
        .unwrap_or_else(|_| StatusCode::INTERNAL_SERVER_ERROR.into_response())
}

pub async fn download_url_to_truenas(
    state: &AppState,
    url: &str,
    directory: &str,
) -> (bool, String) {
    let parsed = match reqwest::Url::parse(url) {
        Ok(parsed) if matches!(parsed.scheme(), "http" | "https") => parsed,
        _ => return (false, "use an http or https URL".into()),
    };
    let filename = parsed
        .path_segments()
        .and_then(|mut segments| segments.next_back())
        .filter(|name| !name.is_empty())
        .unwrap_or("download.bin")
        .to_string();
    let response = match reqwest::get(parsed).await {
        Ok(response) if response.status().is_success() => response,
        Ok(response) => return (false, format!("download failed with {}", response.status())),
        Err(error) => return (false, error.to_string()),
    };
    if response.content_length().unwrap_or(0) > 512 * 1024 * 1024 {
        return (false, "files over 512 MiB are not supported yet".into());
    }
    let path =
        PathBuf::from(&state.config.data_dir).join(format!("download-{}", uuid::Uuid::new_v4()));
    let mut output = match tokio::fs::File::create(&path).await {
        Ok(output) => output,
        Err(error) => return (false, error.to_string()),
    };
    let mut downloaded = 0_u64;
    let mut stream = response.bytes_stream();
    while let Some(chunk) = stream.next().await {
        let chunk = match chunk {
            Ok(chunk) => chunk,
            Err(error) => {
                let _ = tokio::fs::remove_file(&path).await;
                return (false, error.to_string());
            }
        };
        downloaded += chunk.len() as u64;
        if downloaded > 512 * 1024 * 1024 {
            let _ = tokio::fs::remove_file(&path).await;
            return (false, "files over 512 MiB are not supported yet".into());
        }
        if let Err(error) = output.write_all(&chunk).await {
            let _ = tokio::fs::remove_file(&path).await;
            return (false, error.to_string());
        }
    }
    drop(output);
    let client = match client(state).await {
        Ok(client) => client,
        Err(error) => {
            let _ = tokio::fs::remove_file(&path).await;
            return (false, error.to_string());
        }
    };
    let result = client.upload_file(directory, &filename, &path).await;
    let _ = tokio::fs::remove_file(&path).await;
    match result {
        Ok(_) => (true, format!("downloaded {filename}")),
        Err(error) => (false, error.to_string()),
    }
}

pub fn normalize_file_entry(entry: &Value) -> Value {
    let mode = entry.get("mode").and_then(Value::as_u64).unwrap_or(0);
    let modified = entry
        .get("mtime")
        .and_then(Value::as_f64)
        .and_then(|value| DateTime::from_timestamp(value as i64, 0))
        .map(|time: DateTime<Utc>| time.format("%Y-%m-%d %H:%M").to_string())
        .unwrap_or_default();
    json!({
        "name": entry.get("name").and_then(Value::as_str).unwrap_or_default(),
        "path": entry.get("path").and_then(Value::as_str).unwrap_or_default(),
        "type": entry.get("type").and_then(Value::as_str).unwrap_or_default().to_lowercase(),
        "size": entry.get("size").and_then(Value::as_u64).unwrap_or_default(),
        "modified": modified,
        "permissions": format!("{:o}", mode & 0o7777),
    })
}

fn content_disposition(filename: &str) -> String {
    let fallback = filename
        .chars()
        .map(|character| {
            if character.is_ascii_alphanumeric() || matches!(character, '.' | '-' | '_') {
                character
            } else {
                '_'
            }
        })
        .collect::<String>();
    let encoded = utf8_percent_encode(filename, NON_ALPHANUMERIC);
    format!("attachment; filename=\"{fallback}\"; filename*=UTF-8''{encoded}")
}

async fn client(state: &AppState) -> Result<TrueNasClient, TrueNasError> {
    let settings = state.settings.read().await.clone();
    TrueNasClient::new(
        &settings.server_address,
        settings.truenas_username(),
        &settings.api_key,
        &settings.certificate_fingerprint,
    )
}

fn error_response(status: StatusCode, error: TrueNasError) -> Response {
    (status, Json(json!({"error": error.to_string()}))).into_response()
}

#[allow(dead_code)]
fn upload_target(directory: &str, filename: &str) -> String {
    join_remote_path(directory, filename)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn file_entries_are_normalized_for_the_frontend() {
        let entry = json!({
            "name": "media",
            "path": "/mnt/tank/media",
            "type": "DIRECTORY",
            "size": 4096,
            "mode": 16877,
            "mtime": 0.0
        });
        let normalized = normalize_file_entry(&entry);
        assert_eq!(normalized["type"], "directory");
        assert_eq!(normalized["permissions"], "755");
        assert_eq!(normalized["modified"], "1970-01-01 00:00");
    }

    #[tokio::test]
    async fn url_downloads_reject_non_http_urls() {
        let dir = tempfile::tempdir().unwrap();
        let state = AppState::new(crate::config::Config {
            host: "127.0.0.1".parse().unwrap(),
            port: 0,
            data_dir: dir.path().to_string_lossy().into_owned(),
            session_key: "session".into(),
            dev_mode: true,
        })
        .await
        .unwrap();
        let (ok, message) = download_url_to_truenas(&state, "file:///etc/passwd", "/mnt").await;
        assert!(!ok);
        assert_eq!(message, "use an http or https URL");
    }

    #[test]
    fn remote_paths_use_only_the_file_name() {
        assert_eq!(
            join_remote_path("/mnt/tank", "../photo.jpg"),
            "/mnt/tank/photo.jpg"
        );
        assert_eq!(
            join_remote_path("/mnt/tank/", "folder\\\\photo.jpg"),
            "/mnt/tank/photo.jpg"
        );
    }

    #[test]
    fn download_names_are_safely_encoded() {
        let header = content_disposition("my file \"one\".txt");
        assert!(header.contains("my_file__one_.txt"));
        assert!(header.contains("filename*=UTF-8''"));
    }
}
