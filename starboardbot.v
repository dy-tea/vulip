import zulip

struct ReactionBot {}

fn (mut b ReactionBot) handle_event(client &zulip.Client, event zulip.Event) {
	match event {
		zulip.ReactionEvent {
			// TODO
			println('reacted')
		}
		else {
			eprintln('GOT UNSUBSCRIBED MESSAGE ${event}')
		}
	}
}

fn main() {
	cfg_path := './zuliprc'
	client := zulip.new_client_from_config(cfg_path) or {
		eprintln('Failed to init client: ${err.msg()}')
		return
	}
	mut bot := ReactionBot{}
	client.run(mut bot, [.reaction], 1000) or { eprintln('Bot exited: ${err.msg()}') }
}
