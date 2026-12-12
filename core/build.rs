fn main() {
    uniffi::generate_scaffolding("src/lumina.udl").expect("Failed to generate UniFFI scaffolding");
}
