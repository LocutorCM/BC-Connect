import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

test("server defines phone validation and does not integrate Firebase or paid PSTN", async()=>{
 const source=await readFile(new URL("../server.js",import.meta.url),"utf8");
 assert.match(source,/const PHONE = \/\^\\\+\[1-9\]/);
 assert.match(source,/call-offer/);
 assert.doesNotMatch(source,/firebase-admin|twilio|telnyx/i);
});
