module zulip

import x.json2

pub struct EventQueue {
pub:
	queue_id string
pub mut:
	last_event_id i64
}

pub enum StreamType {
	stream
	private
}

pub enum EventType {
	alert_words
	attachment
	custom_profile_fields
	default_stream_groups
	default_streams
	delete_message
	drafts
	channel_folder
	has_zoom_token
	heartbeat
	invites_changed
	message
	muted
	muted_topics
	muted_users
	navigation_view
	onboarding_steps
	presence
	push_device
	reaction
	realm
	realm_bot
	realm_domains
	realm_emoji
	realm_export
	realm_export_consent
	realm_filters
	realm_linkifiers
	realm_playgrounds
	realm_user
	realm_user_settings_defaults_update
	reminders_add
	reminders_remove
	restart
	saved_snippets
	scheduled_messages
	submessage
	stream
	subscription
	typing
	typing_edit_message
	update_display_settings
	update_global_notifications
	update_message
	update_message_flags
	user_group
	user_settings
	user_status
	user_topic
	web_reload_client
	unknown // for else clause
}

pub enum ReactionType {
	unicode_emoji
	realm_emoji
	zulip_extra_emoji
}

pub enum AttachmentOp {
	add
	remove
	update
}

pub enum DraftsOp {
	add
	remove
	update
}

pub enum ChannelFolderOp {
	add
	reorder
	update
}

pub enum NavigationViewOp {
	add
	remove
	update
}

pub enum ReactionOp {
	add
	remove
}

pub enum RealmOp {
	deactivated
	update
	update_dict
}

pub enum RealmBotOp {
	add
	delete
	remove
	update
}

pub enum RealmDomainsOp {
	add
	change
	remove
}

pub enum RealmEmojiOp {
	update
}

pub enum RealmUserOp {
	add
	remove
	update
}

pub enum SavedSnippetsOp {
	add
	remove
	update
}

pub enum StreamOp {
	create
	delete
	update
}

pub enum SubscriptionOp {
	add
	peer_add
	peer_remove
	remove
	update
}

pub enum TypingOp {
	start
	stop
}

pub enum TypingEditMessageOp {
	start
	stop
}

pub enum UpdateMessageFlagsOp {
	add
	remove
}

pub enum UserGroupOp {
	add
	add_members
	add_subgroups
	remove
	remove_members
	remove_subgroups
	update
}

pub enum UserSettingsOp {
	update
}

pub struct MessageEvent {
pub:
	id      int
	rtyp    EventType @[json: 'type']
	message Message
	flags   json2.Any
}

pub struct Message {
pub:
	id                i64
	sender_id         int
	content           string
	recipient_id      int
	timestamp         f64
	client            string
	subject           string
	topic_links       json2.Any
	is_me_message     bool
	reactions         []Reaction
	submessages       json2.Any
	sender_full_name  string
	sender_email      string
	sender_realm_str  string
	display_recipient string
	rtyp              StreamType @[json: 'type']
	stream_id         int
	avatar_url        ?string
	content_type      string
}

pub struct Reaction {
pub:
	emoji_name    string
	emoji_code    string
	reaction_type ReactionType
	user_id       int
}

pub struct ReactionEvent {
pub:
	emoji_name    string
	emoji_code    string
	id            int
	message_id    int
	op            ReactionOp
	reaction_type ReactionType
	rtyp          string @[json: 'type']
	user_id       int
	user          struct {
	pub:
		email     string
		full_name string
		user_id   int
	}
}

pub type Event = MessageEvent | ReactionEvent
