@extern(embed)

package realworld

code: state: migrations: {
	"20261209_access":         _ @embed(file="authorization/installed/20261209_access.json")
	"20261209_rego_authority": _ @embed(file="authorization/installed/20261209_rego_authority.json")
}

loop: surface: checks: authorization: {
	verb: "test"
	cmds: ["deno test --config tests/deno.json --lock tests/deno.lock --frozen --allow-read tests/authorization.test.ts"]
	note: "RealWorld permissions before and after upgrading a populated database to the app's Rego policy"
}
