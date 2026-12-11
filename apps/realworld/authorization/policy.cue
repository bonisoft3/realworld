package authorization

import "bonisoft.org/plugins/pronto"

revisions: [string]: pronto.#RegoRevision

#Resource: {
	publicRead: *false | bool
	owner:      *"id" | string
	actions:    *[] | [...string]
}
_owned:   ["select", "insert", "update", "delete"]
_content: {publicRead: true, owner: "author_id", actions: ["insert", "update", "delete"]}
resources: [string]: #Resource
resources: {
	app_user: {publicRead: true, actions: ["update"]}
	me: actions: ["select"]
	article:        _content
	comment:        _content
	favorite:       {owner: "user_id", actions: _owned}
	bookmark:       {owner: "user_id", actions: _owned}
	follow:         {owner: "follower_id", actions: _owned}
	favorite_count: {owner: "user_id", actions: _owned}
	article_tag: publicRead:    true
	article_stats: publicRead:  true
	tag_count: publicRead:      true
	favorite_index: publicRead: true
}
schemaBindings: pronto.#RegoBindings
schemaBindings: {for t, r in resources {(t): {if len(r.actions) > 0 {(r.owner): "uuid"}}}}
revisions: "20261209_access": {
	module: "20261209_access.rego"
	filters: {
		for t, r in resources for role in ["anon", "app_user"] for action in ["select", "insert", "update", "delete"] if role != "anon" || action == "select" {
			"\(t)_\(role)_\(action)": {
				rule:     "realworld/allow"
				input:    {public_read: r.publicRead, owner_actions: r.actions, "role": role, "action": action}
				mappings: {row: {"$self": t, if len(r.actions) > 0 {owner: r.owner}}, actor: {"$self": "pronto_actor"}}
			}
		}
	}
}
