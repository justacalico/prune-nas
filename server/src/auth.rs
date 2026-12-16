use argon2::password_hash::{PasswordHash, PasswordHasher, PasswordVerifier, SaltString};
use argon2::Argon2;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use base64::Engine;
use chrono::{Duration, Utc};
use hmac::{Hmac, Mac};
use rand::rngs::OsRng;
use sha2::Sha256;
use totp_rs::{Algorithm, Secret, TOTP};

type HmacSha256 = Hmac<Sha256>;

pub fn hash_password(password: &str) -> anyhow::Result<String> {
    let salt = SaltString::generate(&mut OsRng);
    Ok(Argon2::default()
        .hash_password(password.as_bytes(), &salt)
        .map_err(|e| anyhow::anyhow!(e.to_string()))?
        .to_string())
}

pub fn verify_password(hash: &str, password: &str) -> bool {
    let Ok(parsed) = PasswordHash::new(hash) else {
        return false;
    };
    Argon2::default()
        .verify_password(password.as_bytes(), &parsed)
        .is_ok()
}

pub fn issue_session(username: &str, session_key: &str) -> String {
    let expires = (Utc::now() + Duration::days(7)).timestamp();
    let payload = format!("{expires}:{username}");
    let signature = sign(session_key, payload.as_bytes());
    format!(
        "{}.{}",
        URL_SAFE_NO_PAD.encode(payload),
        URL_SAFE_NO_PAD.encode(signature)
    )
}

pub fn verify_session(token: &str, session_key: &str) -> Option<String> {
    let (payload64, signature64) = token.split_once('.')?;
    let payload = URL_SAFE_NO_PAD.decode(payload64).ok()?;
    let signature = URL_SAFE_NO_PAD.decode(signature64).ok()?;
    let expected = sign(session_key, &payload);
    if signature != expected {
        return None;
    }
    let payload = String::from_utf8(payload).ok()?;
    let (expires, username) = payload.split_once(':')?;
    let expires = expires.parse::<i64>().ok()?;
    if expires <= Utc::now().timestamp() {
        return None;
    }
    Some(username.to_string())
}

pub fn verify_totp(encoded_secret: &str, token: &str) -> bool {
    if token.is_empty() {
        return false;
    }
    let Ok(secret) = Secret::Encoded(encoded_secret.to_string()).to_bytes() else {
        return false;
    };
    let Ok(totp) = TOTP::new(
        Algorithm::SHA1,
        6,
        1,
        30,
        secret,
        Some("Prune".into()),
        "owner".into(),
    ) else {
        return false;
    };
    totp.check_current(token).unwrap_or(false)
}

fn sign(session_key: &str, payload: &[u8]) -> Vec<u8> {
    let mut mac =
        HmacSha256::new_from_slice(session_key.as_bytes()).expect("hmac accepts any key length");
    mac.update(payload);
    mac.finalize().into_bytes().to_vec()
}

pub fn cookie_value(headers: &axum::http::HeaderMap, name: &str) -> Option<String> {
    for value in headers.get_all(axum::http::header::COOKIE) {
        let Ok(value) = value.to_str() else {
            continue;
        };
        for part in value.split(';') {
            let Some((key, cookie)) = part.trim().split_once('=') else {
                continue;
            };
            if key == name {
                return Some(cookie.to_string());
            }
        }
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn password_hashes_verify() {
        let hash = hash_password("correct horse").unwrap();
        assert!(verify_password(&hash, "correct horse"));
        assert!(!verify_password(&hash, "wrong"));
        assert!(!verify_password("not-a-hash", "correct horse"));
    }

    #[test]
    fn sessions_verify_with_the_same_key() {
        let token = issue_session("owner", "secret");
        assert_eq!(verify_session(&token, "secret").as_deref(), Some("owner"));
        assert_eq!(verify_session(&token, "other"), None);
        assert_eq!(verify_session("bad", "secret"), None);
    }

    #[test]
    fn cookies_are_parsed() {
        let mut headers = axum::http::HeaderMap::new();
        headers.insert(
            axum::http::header::COOKIE,
            "one=1; prune_session=abc; two=2".parse().unwrap(),
        );
        assert_eq!(
            cookie_value(&headers, "prune_session").as_deref(),
            Some("abc")
        );
    }
}
