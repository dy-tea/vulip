import zulip

struct EchoBot {
	zulip.DefaultBotHandler
}

fn (mut b EchoBot) handle_event(client &zulip.Client, event zulip.Event) {
	match event {
		zulip.MessageEvent {
			message := event.message
			if message.client == 'v.http' {
				return
			}
			client.send_message(zulip.SendMsgRequest{
				rtyp:    message.rtyp
				to:      message.stream_id
				content: message.content
				topic:   message.subject
			}) or { eprintln(err) }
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
	mut bot := EchoBot{}
	client.run(mut bot, [.message], 1000) or { eprintln('Bot exited: ${err.msg()}') }
}
