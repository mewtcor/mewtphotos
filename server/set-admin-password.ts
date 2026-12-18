// `npm run set-admin-password [-- --clear]`: set or remove the dashboard password that lets other devices on the
// home network open the dashboard. Prompts with hidden input; never takes the password as an argument.
// Setting, changing or clearing the password signs out every dashboard session.
import { mkdirSync } from 'node:fs';
import { createInterface } from 'node:readline';
import { MIN_PASSWORD_LENGTH, setAdminPassword } from './admin-auth.ts';
import { dataDir, dbFile } from './config.ts';
import { openDb } from './db.ts';

/** Reads one line from the terminal without echoing it. */
function promptHidden(question: string): Promise<string> {
  const { stdin, stdout } = process;
  return new Promise((resolve) => {
    stdout.write(question);
    stdin.setRawMode(true);
    stdin.resume();
    stdin.setEncoding('utf8');
    let input = '';
    const onData = (chunk: string) => {
      for (const ch of chunk) {
        if (ch === '\r' || ch === '\n') {
          stdin.setRawMode(false);
          stdin.pause();
          stdin.off('data', onData);
          stdout.write('\n');
          resolve(input);
          return;
        }
        if (ch === '\u0003') {
          stdin.setRawMode(false);
          stdout.write('\nCancelled. Nothing was changed.\n');
          process.exit(130);
        }
        if (ch === '\u007f' || ch === '\b') input = input.slice(0, -1);
        else if (ch >= ' ') input += ch;
      }
    };
    stdin.on('data', onData);
  });
}

/** Without a terminal (for scripting), the password is the first line of stdin. */
async function readPipedLine(): Promise<string> {
  const rl = createInterface({ input: process.stdin });
  for await (const line of rl) {
    rl.close();
    return line;
  }
  return '';
}

const clear = process.argv.includes('--clear');
const unknown = process.argv.slice(2).filter((a) => a !== '--clear');
if (unknown.length > 0) {
  console.error('Usage: set-admin-password [--clear]\nThe password is asked for interactively; it is never passed as an argument.');
  process.exit(2);
}

let password: string | null = null;
if (!clear) {
  if (process.stdin.isTTY) {
    password = await promptHidden('New dashboard password: ');
    const again = await promptHidden('Repeat the password: ');
    if (password !== again) {
      console.error('The two passwords do not match. Nothing was changed.');
      process.exit(1);
    }
  } else {
    password = await readPipedLine();
  }
  if (password.length < MIN_PASSWORD_LENGTH) {
    console.error(`Use at least ${MIN_PASSWORD_LENGTH} characters. Nothing was changed.`);
    process.exit(1);
  }
}

const dir = dataDir();
mkdirSync(dir, { recursive: true });
const db = openDb(dbFile(dir));
await setAdminPassword(db, password);
db.close();
console.log(clear
  ? 'Dashboard password removed and every dashboard session signed out. The dashboard now works only on the server computer itself.'
  : 'Dashboard password saved. Existing dashboard sessions were signed out. Open http://<server address>:<port>/dashboard from a device on your home network and log in.');
