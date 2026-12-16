use std::env;
use std::net::IpAddr;

#[derive(Clone, Debug)]
pub struct Config {
    pub host: IpAddr,
    pub port: u16,
    pub data_dir: String,
    pub session_key: String,
    pub dev_mode: bool,
}

impl Config {
    pub fn from_env() -> Self {
        let host = env::var("PRUNE_HOST")
            .unwrap_or_else(|_| "0.0.0.0".into())
            .parse()
            .unwrap_or([0, 0, 0, 0].into());
        let port = env::var("PRUNE_PORT")
            .ok()
            .and_then(|v| v.parse().ok())
            .unwrap_or(8484);
        let data_dir = env::var("PRUNE_DATA_DIR").unwrap_or_else(|_| "data".into());
        let session_key =
            env::var("PRUNE_SESSION_KEY").unwrap_or_else(|_| uuid::Uuid::new_v4().to_string());
        let dev_mode = env::var("PRUNE_DEV")
            .map(|v| v == "1" || v == "true")
            .unwrap_or(false);
        Self {
            host,
            port,
            data_dir,
            session_key,
            dev_mode,
        }
    }
}
