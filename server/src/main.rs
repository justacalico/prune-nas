use prune::api::router;
use prune::config::Config;
use prune::state::AppState;
use tracing_subscriber::EnvFilter;

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    tracing_subscriber::fmt()
        .with_env_filter(EnvFilter::from_default_env())
        .init();
    let config = Config::from_env();
    let state = AppState::new(config.clone()).await?;
    let app = router(state);
    let listener = tokio::net::TcpListener::bind((config.host, config.port)).await?;
    tracing::info!(host = %config.host, port = config.port, "prune listening");
    axum::serve(listener, app).await?;
    Ok(())
}
