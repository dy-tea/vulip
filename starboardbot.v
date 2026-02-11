import zulip
import arrays
import maps
import regex

struct RingBuffer[T] {
	cap int
mut:
	ptr int
	data []T
}

// create a RingBuffer with a given capacity
fn RingBuffer.new[T](cap T) RingBuffer[T] {
	return RingBuffer[T] {
		cap: cap
		data: []T{cap: cap, len: cap}
	}
}

// add a value to the buffer, will overwrite from oldest value if buffer is full
fn (mut r RingBuffer[T]) push(val T) {
	r.data[r.ptr] = val
	r.ptr = (r.ptr + 1) % r.cap
}

// check if the buffer contains a value
fn (r RingBuffer[T]) contains(val T) bool {
	return r.data.contains(val)
}

struct ReactionBot {
	zulip.DefaultBotHandler
mut:
	reaction_threshold int = 5
	id_cache RingBuffer[int] = RingBuffer.new[int](1024)
}

fn (mut b ReactionBot) handle_event(client &zulip.Client, event zulip.Event) {
	match event {
		zulip.ReactionEvent {
			println(event)
			// get message info where reaction occurred
			message := client.get_raw_message(event.message_id) or {
				eprintln(err)
				return
			}
			msg := message.message

			// get reaction counts
			reaction_counts := maps.flat_map[string, []zulip.Reaction, int](arrays.group_by(msg.reactions,
				fn (r zulip.Reaction) string {
				return '${r.reaction_type}:${r.emoji_code}'
			}), fn (_ string, value []zulip.Reaction) []int {
				return [value.len]
			})

			// check if any reaction count is greater than or equal to the threshold
			if reaction_counts.any(fn [b] (count int) bool {
				return count >= b.reaction_threshold
			})
			{
				// add message id to cache
				if b.id_cache.contains(event.message_id) {
					eprintln('CACHE HIT FOR MESSAGE ID ${event.message_id}')
					return
				}
				b.id_cache.push(event.message_id)

				// build message content
				message_url := '${client.site}/#narrow/channel/${msg.stream_id}-${msg.display_recipient}/topic//near/${event.message_id}'
				mut content := '@_**${msg.sender_full_name}|${msg.sender_id}** [said](${message_url}):\n```quote\n#{message.raw_content}\n```'

				// parse all image links from message markdown and insert below for embeds
				mut re := regex.regex_opt(r'!?\[([^\]]*)\]\(([^\)]+)\)') or { panic(err) }

				mut text := message.raw_content
				for {
					start, end := re.match_string(text)
					if start < 0 {
						break
					}
					if re.groups.len >= 4 {
						url := text[re.groups[2]..re.groups[3]]
						content += '\n[${url.all_after_last('/')}](${url})'
					}
					text = text[end..]
				}

				// send starboard message
				client.send_message(zulip.SendMsgRequest {
					rtyp: .stream,
					to: message.message.stream_id, // for testing send in same channel
					content: content,
				}) or {
					eprintln(err)
				}
			}
		}
		else {
			// this should only happen if you subscribed to the wrong event type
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
