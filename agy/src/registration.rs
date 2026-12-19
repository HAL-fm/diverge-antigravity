//! One-time agent registration for the container's life.

use std::sync::OnceLock;

use crate::agent::Agent;

static AGENT: OnceLock<Agent> = OnceLock::new();

pub fn register(agent: Agent) -> Result<(), Box<Agent>> {
    AGENT.set(agent).map_err(Box::new)
}

pub fn registered() -> Option<Agent> {
    AGENT.get().cloned()
}
