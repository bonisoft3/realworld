import { PGlite } from "npm:@electric-sql/pglite@0.5.17";
import { assertEquals, assertRejects } from "jsr:@std/assert@1.0.14";
import { releaseScripts } from "../../../plugins/pronto/bundle/edge-scripts.ts";
import {
	applyScripts,
	recordScripts,
} from "../../../libraries/mecha/packages/pglite-workerd/scripts.ts";

Deno.test("realworld retains its permissions and data across the Rego migration", async () => {
	const app = new URL("../", import.meta.url).pathname;
	const mecha = new URL("../../../libraries/mecha/", import.meta.url).pathname;
	const cluster = JSON.parse(
		await Deno.readTextFile(app + ".pronto/cluster.json"),
	);
	const pgroll = {};
	for await (const file of Deno.readDir(app + ".pronto/database/pgroll")) {
		if (file.name.endsWith(".json")) {
			Object.assign(pgroll, {
				[file.name.slice(0, -5)]: JSON.parse(
					await Deno.readTextFile(app + ".pronto/database/pgroll/" + file.name),
				),
			});
		}
	}
	const { scripts } = await releaseScripts(
		app,
		mecha,
		cluster.migrations,
		pgroll,
	);
	const db = new PGlite();
	const owner = "d3a00001-0000-4000-8000-000000000001";
	const outsider = "d3a00002-0000-4000-8000-000000000002";
	async function as(role: string, id: string, sql: string) {
		return await db.transaction(async (tx) => {
			await tx.exec("SET LOCAL ROLE " + role);
			await tx.query("SELECT set_config('request.jwt.claims',$1,true)", [
				JSON.stringify({ sub: id }),
			]);
			await tx.exec("SELECT public.app_pre_request()");
			return (await tx.query<{ id: string }>(sql)).rows;
		});
	}
	async function exercise() {
		const person = (id: string, sql: string) => as("app_user", id, sql);
		assertEquals((await as("anon", "", "SELECT id FROM article")).length, 6);
		for (
			const statement of [
				`INSERT INTO article (author_id, title, body) VALUES ('${owner}', 'anonymous', 'body')`,
				`UPDATE article SET title='anonymous' WHERE author_id='${owner}'`,
				`DELETE FROM article WHERE author_id='${owner}'`,
			]
		) {
			await assertRejects(
				() => as("anon", "", statement),
				Error,
				"permission denied",
			);
		}
		assertEquals(await person(owner, "SELECT id FROM me"), [{ id: owner }]);
		assertEquals(await person(outsider, "SELECT id FROM me"), [{
			id: outsider,
		}]);
		assertEquals(
			await person(
				owner,
				`UPDATE app_user SET bio='tested' WHERE id='${owner}' RETURNING id`,
			),
			[{ id: owner }],
		);
		assertEquals(
			await person(
				outsider,
				`UPDATE app_user SET bio='no' WHERE id='${owner}' RETURNING id`,
			),
			[],
		);
		await assertRejects(
			() => person(owner, "UPDATE app_user SET handle='renamed'"),
			Error,
			"permission denied",
		);
		assertEquals(await person(owner, "DELETE FROM me RETURNING id"), []);
		assertEquals(
			await person(
				outsider,
				`UPDATE article SET title='no' WHERE author_id='${owner}' RETURNING id`,
			),
			[],
		);
		await assertRejects(
			() =>
				person(
					owner,
					`INSERT INTO article(author_id,title,body) VALUES ('${outsider}','forged','body')`,
				),
			Error,
			"row-level security",
		);
		const created = await person(
			owner,
			"INSERT INTO article(title,body) VALUES ('test','body') RETURNING id",
		);
		const id = created[0].id;
		assertEquals(
			await person(
				owner,
				`UPDATE article SET title='edited' WHERE id='${id}' RETURNING id`,
			),
			[{ id }],
		);
		await assertRejects(
			() =>
				person(
					owner,
					`UPDATE article SET author_id='${outsider}' WHERE id='${id}'`,
				),
			Error,
		);
		assertEquals(
			await person(owner, `DELETE FROM article WHERE id='${id}' RETURNING id`),
			[{ id }],
		);
	}
	const probeArticle = "d3a00003-0000-4000-8000-000000000003";
	const projections = [
		{
			table: "article_stats",
			key: "article_id",
			id: probeArticle,
			field: "favorite_count",
			insert:
				`(article_id, favorite_count, counted_txid) VALUES ('${probeArticle}', 1, 1)`,
		},
		{
			table: "tag_count",
			key: "id",
			id: "access-check",
			field: "article_count",
			insert: "(id, article_count) VALUES ('access-check', 1)",
		},
		{
			table: "favorite_index",
			key: "id",
			id: "access-check",
			field: "active",
			insert:
				`(id, user_id, article_id, active, favorited_at) VALUES ('access-check', '${owner}', '${probeArticle}', true, now())`,
		},
		{
			table: "favorite_count",
			key: "id",
			id: "access-check",
			field: "total_at_read",
			insert:
				`(id, user_id, article_id, mine_counted, total_at_read) VALUES ('access-check', '${owner}', '${probeArticle}', 0, 1)`,
		},
	];
	async function checkProjectionWrites() {
		for (const { table, key, id, field, insert } of projections) {
			const where = `WHERE ${key} = '${id}'`;
			const snapshot = async () =>
				(await db.query(`SELECT * FROM ${table} ${where}`)).rows;
			const before = await snapshot();
			assertEquals(before.length, 1, table);
			const update =
				`UPDATE ${table} SET ${field} = ${field} ${where} RETURNING ${key}`;
			const remove = `DELETE FROM ${table} ${where} RETURNING ${key}`;
			for (
				const statement of [`INSERT INTO ${table} ${insert}`, update, remove]
			) {
				await assertRejects(
					() => as("anon", "", statement),
					Error,
					"permission denied",
				);
			}
			for (
				const actor of table === "favorite_count"
					? [outsider]
					: [owner, outsider]
			) {
				await assertRejects(
					() => as("app_user", actor, `INSERT INTO ${table} ${insert}`),
					Error,
					"row-level security",
				);
				assertEquals(await as("app_user", actor, update), []);
				assertEquals(await as("app_user", actor, remove), []);
			}
			assertEquals(await snapshot(), before);
			if (table === "favorite_count") {
				assertEquals((await as("app_user", owner, update)).length, 1);
			}
		}
	}
	try {
		const legacy = scripts.filter((s) =>
			!s.name.includes("20261209_rego_authority")
		);
		const before = legacy.filter((s) => !s.name.includes("20261209_access"));
		assertEquals(before.length + 1, legacy.length);
		assertEquals(legacy.length + 1, scripts.length);
		await recordScripts(db, []);
		await applyScripts(db, before, () => {});
		for (const { table, insert } of projections) {
			await db.exec(`INSERT INTO ${table} ${insert}`);
		}
		await exercise();
		await checkProjectionWrites();
		const inventory = async () =>
			(await db.query<{ tablename: string }>(
				"SELECT tablename, policyname, permissive, roles, cmd FROM pg_policies WHERE schemaname='public' ORDER BY tablename, policyname",
			)).rows;
		const previous = await inventory();
		const tables = [...new Set(previous.map((row) => row.tablename))];
		assertEquals(tables.length, 12);
		async function visibleRows() {
			const result = [];
			for (const table of tables) {
				for (
					const [role, id] of [["anon", ""], ["app_user", owner], [
						"app_user",
						outsider,
					]]
				) {
					result.push(
						await as(
							role,
							id,
							`SELECT to_jsonb(t) AS row FROM public.${table} t ORDER BY to_jsonb(t)`,
						),
					);
				}
			}
			return result;
		}
		const visibleBefore = await visibleRows();
		await applyScripts(db, legacy, () => {});
		assertEquals(await inventory(), previous);
		await applyScripts(db, scripts, () => {});
		assertEquals(await visibleRows(), visibleBefore);
		await exercise();
		await checkProjectionWrites();
		assertEquals(await applyScripts(db, scripts, () => {}), []);
		const beforeReplay = await visibleRows();
		await db.exec(
			await Deno.readTextFile(
				app + ".pronto/database/migrations/006_policies.sql",
			),
		);
		assertEquals(await visibleRows(), beforeReplay);
		await exercise();
		await checkProjectionWrites();
	} finally {
		await db.close();
	}
});
