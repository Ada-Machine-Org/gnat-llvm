//  Test of what build-wasi-compiler.sh makes: compile, bind and link a small
//  program for each back end, under node:wasi and with the native toolchain
//  of the same sources. Both must write the same files, byte for byte.
//
//  Usage: node --no-warnings test-wasi-compiler.mjs WASM_DIR TOOLCHAIN BB_RUNTIMES
//
//    WASM_DIR     has gnat1.wasm.gz and gnatbind.wasm.gz
//    TOOLCHAIN    a gnat_llvm toolchain made by make-dist.sh
//    BB_RUNTIMES  checkout of bb-runtimes, for its versions of system.ads
//
//  Exit status: 0 if every check passed

import { spawnSync } from 'node:child_process'
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, openSync, closeSync,
         readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join, resolve } from 'node:path'
import { WASI } from 'node:wasi'
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads'
import { gunzipSync } from 'node:zlib'

if (!isMainThread) {
  //  One run of a tool. Its output goes to a file next to the directory.
  const { module, args, dir } = workerData
  const out = openSync(dir + '.out', 'w')
  const wasi = new WASI({ version: 'preview1', args, env: { PWD: '/', PATH: '/' },
                          preopens: { '/': dir }, stdout: out, stderr: out })
  let status
  try {
    status = wasi.start(await WebAssembly.instantiate(module, wasi.getImportObject()))
  } catch (e) {
    status = String(e.stack)
  }
  closeSync(out)
  parentPort.postMessage(status)
} else {
  const [wasmDir, toolchain, bbRuntimes] = process.argv.slice(2).map(p => resolve(p))
  const load = f => WebAssembly.compile(gunzipSync(readFileSync(join(wasmDir, f))))
  const [gnat1, gnatbind] = await Promise.all(['gnat1.wasm.gz', 'gnatbind.wasm.gz'].map(load))
  const modules = { 'llvm-gnat1': gnat1, 'ld.lld': gnat1, 'llvm-gnatbind': gnatbind }

  const wasm = (tool, args, dir) => new Promise((done, fail) => {
    //  The front end recurses deeply; so much stack has a worker of a browser
    const w = new Worker(new URL(import.meta.url), {
      workerData: { module: modules[tool], args: [tool, ...args], dir },
      resourceLimits: { stackSizeMb: 16 } })
    w.once('message', status => done({ status, out: readFileSync(dir + '.out', 'utf8') }))
    w.once('error', fail)
  })
  const native = (tool, args, dir) => {
    const r = spawnSync(join(toolchain, 'bin', tool), args,
                        { cwd: dir, encoding: 'utf8', env: { PATH: '/' } })
    return { status: r.status ?? String(r.error || r.signal), out: r.stdout + r.stderr }
  }

  const sources = {
    'last_chance.ads': `package Last_Chance is
   procedure Handler (Msg : Integer; Line : Integer)
     with Export, Convention => C, External_Name => "__gnat_last_chance_handler", No_Return;
end Last_Chance;
`,
    'last_chance.adb': `package body Last_Chance is
   procedure Handler (Msg : Integer; Line : Integer) is
   begin
      loop
         null;
      end loop;
   end Handler;
end Last_Chance;
`,
    'q.ads': `generic
   type T is range <>;
package Q is
   type Buf is array (Positive range <>) of T;
   type Shape is record
      Size : T := T'Last;
   end record;
   function Area (S : Shape) return T is (S.Size / 2);
   function Sum (B : Buf) return T;
end Q;
`,
    'q.adb': `package body Q is
   function Sum (B : Buf) return T is
      S : T := 0;
   begin
      for X of B loop
         S := S + X;
      end loop;
      return S;
   end Sum;
end Q;
`,
    //  With characters outside of ASCII, as UTF-8 and in brackets
    'main.adb': `with Last_Chance;
with Q;
procedure Main is
   type Größe is range -1_000 .. 1_000;
   package P is new Q (Größe);
   Result : Größe with Volatile;
   Letter : Wide_Character := 'π' with Volatile;
   Other  : Wide_Character := '["03C0"]' with Volatile;
begin
   Result := P.Sum ([1, 2, 3, Größe (Integer'(4))]);
   if Letter /= Other then
      raise Program_Error;
   end if;
   Result := Result + P.Area (P.Shape'(Size => Result));
end Main;
`,
    'wrong.adb': `procedure Wrong is
   X : Integer := "text";
begin
   null;
end Wrong;
`,
  }

  const targets = [
    ['arm', ['--target=thumbv6m-none-eabi', '-mcpu=cortex-m0plus'], 'cortex-m0plus'],
    ['avr', ['--target=avr', '-mcpu=atmega328p'], 'atmega328p'],
    ['riscv', ['--target=riscv32-none-elf', '-march=rv32imc', '-mabi=ilp32'], 'generic-rv32'],
  ]

  //  The binder names the library of its own installation in a comment
  const read = file => {
    const bytes = readFileSync(file)
    return file.endsWith('.adb')
      ? Buffer.from(bytes.toString('latin1').replace(/^ +-- +-L\/.*\n/gm, ''), 'latin1') : bytes
  }

  let failed = 0
  const work = mkdtempSync(join(tmpdir(), 'gnat-wasi-'))
  await Promise.all(targets.map(async ([name, target, cpu]) => {
    const dirs = ['wasm', 'native'].map(k => join(work, `${name}-${k}`))
    //  The same time stamps for both: they are in the .ali files
    for (const d of dirs) {
      mkdirSync(join(d, 'rts'), { recursive: true })
      for (const [f, text] of Object.entries(sources)) writeFileSync(join(d, f), text)
      copyFileSync(join(bbRuntimes, `src/system/system-xi-${name}.ads`), join(d, 'rts/system.ads'))
    }
    const stamp = spawnSync('touch', ['-t', '202601010000',
      ...dirs.flatMap(d => [...Object.keys(sources), 'rts/system.ads'].map(f => join(d, f)))])
    if (stamp.status !== 0) throw new Error('touch: ' + stamp.stderr)

    const step = async (what, tool, args, outputs, expected = 0) => {
      const [w, n] = [await wasm(tool, args, dirs[0]), native(tool, args, dirs[1])]
      const problems = []
      if (n.status !== expected) problems.push(`native: status ${n.status}\n${n.out}`)
      if (w.status !== n.status) problems.push(`WASI: status ${w.status}, not ${n.status}\n${w.out}`)
      else if (w.out !== n.out) problems.push(`messages differ:\n${w.out}---\n${n.out}`)
      for (const f of outputs) {
        const [a, b] = dirs.map(d => existsSync(join(d, f)) ? read(join(d, f)) : null)
        if (!a || !b) problems.push(`${f}: missing${a ? '' : ' (WASI)'}${b ? '' : ' (native)'}`)
        else if (!a.equals(b)) problems.push(`${f} differs`)
      }
      if (problems.length) failed++
      console.log(`${problems.length ? 'FAIL' : 'PASS'}: ${name}: ${what}`)
      if (problems.length) console.log(problems.join('\n'))
    }

    const compile = [...target, '-O2', '-g', '-gnat2022', '-nostdinc', '-Irts']
    const units = ['system', 'last_chance', 'q', 'main']
    const file = u => u === 'system' ? 'rts/system.ads' : u + '.adb'
    for (const u of units) {
      const own = u === 'system' ? ['-gnatg'] : ['-gnatW8']
      await step(`compile ${u}`, 'llvm-gnat1', ['-c', ...compile, ...own, file(u)], [u + '.o', u + '.ali'])
      await step(`compile ${u} to bitcode`, 'llvm-gnat1',
                 ['-c', '-emit-llvm', ...compile, ...own, file(u)], [u + '.bc', u + '.ali'])
    }
    await step('error message', 'llvm-gnat1', ['-c', ...compile, 'wrong.adb'], [], 5)
    await step('bind', 'llvm-gnatbind', ['-nostdlib', '-nostdinc', '-I.', '-Irts', 'main.ali',
               '-o', 'b__main.adb'], ['b__main.ads', 'b__main.adb'])
    for (const [kind, ...emit] of [['o'], ['bc', '-emit-llvm']])
      await step(`compile the binder file (.${kind})`, 'llvm-gnat1',
                 ['-c', ...emit, ...compile, '-gnatA', '-gnatws', 'b__main.adb'], ['b__main.' + kind])
    //  Without the C library and a start file, so some symbols are missing
    const link = ['--gc-sections', '-e', 'main', '--unresolved-symbols=ignore-all']
    const files = kind => ['b__main', ...units].map(u => `${u}.${kind}`)
    await step('link', 'ld.lld', [...link, ...files('o'), '-o', 'main.elf'], ['main.elf'])
    await step('link with LTO', 'ld.lld', [...link, '--lto-O2', `-plugin-opt=mcpu=${cpu}`,
               ...files('bc'), '-o', 'lto.elf'], ['lto.elf'])
  }))
  if (failed) console.log(`${failed} failed; files in ${work}`)
  else rmSync(work, { recursive: true })
  process.exitCode = failed ? 1 : 0
}
