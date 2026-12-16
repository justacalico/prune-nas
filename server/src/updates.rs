use serde_json::{json, Value};

pub async fn check_updates() -> Value {
    let current = env!("CARGO_PKG_VERSION")
        .trim_start_matches('v')
        .to_string();
    let url = "https://gitlab.com/api/v4/projects/HttpAnimations%2Fprune-nas/releases?per_page=100&order_by=released_at&sort=desc";
    let client = match reqwest::Client::builder()
        .user_agent("prune-update-check")
        .build()
    {
        Ok(client) => client,
        Err(_) => return failed(current),
    };
    let response = match client.get(url).send().await {
        Ok(response) => response,
        Err(_) => return failed(current),
    };
    let releases = match response.json::<Vec<Value>>().await {
        Ok(releases) => releases,
        Err(_) => return failed(current),
    };
    let mut latest: Option<(semverish::Version, String)> = None;
    for release in releases {
        let tag = release
            .get("tag_name")
            .and_then(Value::as_str)
            .unwrap_or_default();
        let normalized = tag.trim_start_matches('v');
        if let Ok(version) = semverish::Version::parse(normalized) {
            if latest
                .as_ref()
                .map(|(old, _)| version > *old)
                .unwrap_or(true)
            {
                latest = Some((version, tag.to_string()));
            }
        }
    }
    let Some((latest, tag)) = latest else {
        return json!({"failed":false,"update_available":false,"current_version":current,"latest_version":current,"release_url":"","releases_url":"https://gitlab.com/HttpAnimations/prune-nas/-/releases"});
    };
    let current_version = semverish::Version::parse(&current)
        .unwrap_or_else(|_| semverish::Version::parse("0.0.0").unwrap());
    let newer = latest > current_version;
    json!({
        "failed": false,
        "update_available": newer,
        "current_version": current,
        "latest_version": latest.to_string(),
        "release_url": format!("https://gitlab.com/HttpAnimations/prune-nas/-/releases/{tag}"),
        "releases_url": "https://gitlab.com/HttpAnimations/prune-nas/-/releases",
    })
}

fn failed(current: String) -> Value {
    json!({"failed":true,"update_available":false,"current_version":current,"latest_version":"","release_url":"","releases_url":"https://gitlab.com/HttpAnimations/prune-nas/-/releases"})
}

mod semverish {
    use std::cmp::Ordering;
    use std::fmt;

    #[derive(Clone, Debug, Eq, PartialEq)]
    pub struct Version(pub u64, pub u64, pub u64);

    impl Version {
        pub fn parse(input: &str) -> Result<Self, ()> {
            let core = input.split(['-', '+']).next().unwrap_or(input);
            let mut parts = core.split('.');
            let major = parts.next().and_then(|v| v.parse().ok()).ok_or(())?;
            let minor = parts.next().and_then(|v| v.parse().ok()).ok_or(())?;
            let patch = parts.next().and_then(|v| v.parse().ok()).ok_or(())?;
            Ok(Self(major, minor, patch))
        }
    }

    impl PartialOrd for Version {
        fn partial_cmp(&self, other: &Self) -> Option<Ordering> {
            Some(self.cmp(other))
        }
    }

    impl Ord for Version {
        fn cmp(&self, other: &Self) -> Ordering {
            (self.0, self.1, self.2).cmp(&(other.0, other.1, other.2))
        }
    }

    impl fmt::Display for Version {
        fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
            write!(formatter, "{}.{}.{}", self.0, self.1, self.2)
        }
    }
}
