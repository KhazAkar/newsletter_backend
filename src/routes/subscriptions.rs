use actix_web::{web, HttpResponse, Responder};

#[derive(serde::Deserialize)]
pub struct UserData {
    name: String,
    email: String,
}

pub async fn subscribe(_form: web::Form<UserData>) -> impl Responder {
    HttpResponse::Ok()
}
