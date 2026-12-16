use std::path::PathBuf;
use std::sync::Arc;

use serde::{Deserialize, Serialize};
use tokio::sync::RwLock;

use crate::config::Config;

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(default)]
pub struct StoredSettings {
    pub server_address: String,
    pub api_key: String,
    pub api_username: String,
    pub certificate_fingerprint: String,
    pub owner_username: String,
    pub owner_password_hash: String,
    pub email_webhook: String,
    pub email_recipient: String,
    pub webhook_url: String,
    pub session_key: String,
    pub totp_secret: String,
}

impl StoredSettings {
    pub fn configured(&self) -> bool {
        !self.server_address.is_empty() && !self.api_key.is_empty()
    }

    pub fn truenas_username(&self) -> &str {
        if self.api_username.is_empty() {
            &self.owner_username
        } else {
            &self.api_username
        }
    }
}

#[derive(Clone)]
pub struct AppState {
    pub config: Config,
    pub settings: Arc<RwLock<StoredSettings>>,
    pub pending_totp_secret: Arc<RwLock<String>>,
    settings_path: Arc<PathBuf>,
}

impl AppState {
    pub async fn new(config: Config) -> anyhow::Result<Self> {
        tokio::fs::create_dir_all(&config.data_dir).await?;
        let settings_path = PathBuf::from(&config.data_dir).join("settings.json");
        let settings = if settings_path.exists() {
            let raw = tokio::fs::read_to_string(&settings_path).await?;
            serde_json::from_str(&raw).unwrap_or_default()
        } else {
            StoredSettings::default()
        };
        Ok(Self {
            config,
            settings: Arc::new(RwLock::new(settings)),
            pending_totp_secret: Arc::new(RwLock::new(String::new())),
            settings_path: Arc::new(settings_path),
        })
    }

    pub async fn save_settings(&self, next: StoredSettings) -> anyhow::Result<()> {
        let raw = serde_json::to_vec_pretty(&next)?;
        let tmp = self.settings_path.with_extension("tmp");
        tokio::fs::write(&tmp, raw).await?;
        tokio::fs::rename(&tmp, &*self.settings_path).await?;
        #[cfg(unix)]
        {
            use std::os::unix::fs::PermissionsExt;
            let mut permissions = tokio::fs::metadata(&*self.settings_path)
                .await?
                .permissions();
            permissions.set_mode(0o600);
            tokio::fs::set_permissions(&*self.settings_path, permissions).await?;
        }
        *self.settings.write().await = next;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn truenas_username_falls_back_for_existing_settings() {
        let legacy = StoredSettings {
            owner_username: "owner".into(),
            ..StoredSettings::default()
        };
        assert_eq!(legacy.truenas_username(), "owner");
        let current = StoredSettings {
            owner_username: "owner".into(),
            api_username: "prune".into(),
            ..StoredSettings::default()
        };
        assert_eq!(current.truenas_username(), "prune");
    }
}
