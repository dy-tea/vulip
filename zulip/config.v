module zulip

import os

pub struct Config {
pub:
	email   string
	api_key string
	site    string
	client  string
}

pub fn load_config(path string) !Config {
	if !os.exists(path) {
		return error('config file not found: ${path}')
	}
	content := os.read_file(path)!
	mut cfg := map[string]string{}

	for line in content.split_into_lines() {
		trimmed := line.trim_space()
		if trimmed.len == 0 || trimmed[0] == `#` {
			continue
		}
		if idx := trimmed.index('=') {
			key := trimmed[..idx].trim_space()
			value := trimmed[idx + 1..].trim_space()
			cfg[key] = value
		}
	}
	email := cfg['email'] or { return error('missing email in config') }
	api_key := cfg['key'] or { return error('missing key in config') }
	site := cfg['site'] or { return error('missing site in config') }
	client := cfg['client'] or { 'VZulipBot/0.1' }

	return Config{
		email:   email
		api_key: api_key
		site:    site
		client:  client
	}
}

pub fn new_client_from_config(path string) !Client {
	cfg := load_config(path)!
	return Client.new(cfg.email, cfg.api_key, cfg.site, cfg.client)
}
