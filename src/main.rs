use newsletter::configuration::get_configuration;
use newsletter::startup::run;
use newsletter::telemetry::{get_subscriber, init_subscriber};
use sqlx::postgres::PgPoolOptions;
use std::net::TcpListener;

#[tokio::main]
async fn main() -> Result<(), std::io::Error> {
    let subscriber = get_subscriber("newsletter".into(), "info".into(), std::io::stdout);
    init_subscriber(subscriber);
    let config = get_configuration().expect("Failed to read configuration file.");
    let pg_pool = PgPoolOptions::new().connect_lazy_with(config.db.conn_options());
    let address = format!("{}:{}", config.app_settings.host, config.app_settings.port);
    let listener = TcpListener::bind(address)?;
    run(listener, pg_pool)?.await
}
