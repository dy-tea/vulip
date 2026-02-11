module zulip

import net.http
import time
import x.json2
import arrays

pub interface BotHandler {
mut:
	handle_init(&Client)
	handle_event(client &Client, event Event)
}

// default implementation for handle_init
pub struct DefaultBotHandler {}
 fn (mut d DefaultBotHandler) handle_init(client &Client) {}

pub struct Response {
	result string
	msg    string
	events []json2.Any
}

fn (c &Client) register_queue(event_types []EventType) !EventQueue {
	body := {
		'event_types': '[' + arrays.fold(event_types, '', fn (a string, e EventType) string {
			return '${a},"${e.str()}"'
		})[1..] + ']'
	}
	res := c.do_post('/api/v1/register', body)!

	queue_id := res.as_map()['queue_id'] or { return error('missing queue_id') }.str()
	last_event_id := res.as_map()['last_event_id'] or { json2.Any(i64(0)) }.int()

	return EventQueue{
		queue_id:      queue_id
		last_event_id: last_event_id
	}
}

fn (c &Client) poll_events(q &EventQueue) ![]Event {
	mut params := []string{}
	params << 'queue_id=${q.queue_id}'
	params << 'last_event_id=${q.last_event_id}'
	params << 'dont_block=false'
	query := params.join('&')

	url := '${c.site}/api/v1/events?${query}'

	mut req := http.new_request(.get, url, '')
	req.header.set(.authorization, c.auth_header())
	req.header.set(.content_type, 'application/x-www-form-urlencoded')
	req.read_timeout = 90 * time.second

	resp := req.do() or {
		if err.msg().contains('line: ``') {
			return error('RESPONSE TIMEOUT')
		} else {
			return error('http error: ${err.msg()}')
		}
	}
	if resp.status_code !in [200, 201] {
		return error('zulip http status ${resp.status_code}')
	}

	r := json2.decode[Response](resp.body) or { return error('json decode error: ${err.msg()}') }
	return if r.result == 'success' {
		arrays.fold(r.events, []Event{}, fn (acc []Event, a json2.Any) []Event {
			astr := a.str()
			typ := astr.find_between('"type":"', '"')
			etyp := EventType.from_string(typ) or { panic('no such EventType: ${typ}') }
			res := match etyp {
				.message {
					Event(json2.decode[MessageEvent](astr) or { panic(err) })
				}
				.reaction {
					Event(json2.decode[ReactionEvent](astr) or { panic(err) })
				}
				else {
					eprintln('UNSUPPORTED EVENT TYPE ${typ}')
					none
				}
			}
			if r := res {
				return arrays.append(acc, [r])
			}
			return acc
		})
	} else {
		error('error in response: ${r.msg}')
	}
}

pub fn (c &Client) run(mut handler BotHandler, event_types []EventType, poll_ms usize) ! {
	mut queue := c.register_queue(event_types)!
	handler.handle_init(c)
	for {
		events := c.poll_events(&queue) or {
			eprintln(err)
			time.sleep(time.millisecond * int(poll_ms))
			continue
		}
		for ev in events {
			spawn handler.handle_event(c, ev)
			if ev.id > queue.last_event_id {
				queue.last_event_id = ev.id
			}
		}
	}
}
