import {spawnSync} from 'node:child_process';
import {resolve} from 'node:path';
import {root} from './db-core.mjs';
const result=spawnSync(process.execPath,[resolve(root,'node_modules/next/dist/bin/next'),'build'],{cwd:root,stdio:'inherit',env:{...process.env,NEXT_DIST_DIR:process.env.VERCEL?'.next':'.next-build'}});process.exitCode=result.status??1;
