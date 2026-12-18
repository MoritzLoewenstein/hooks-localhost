import type { HandleServerError } from '@sveltejs/kit/hooks';
import { initializeWebsocketServer } from '#lib/server/websocket.ts';
import { db } from '#lib/server/db.ts';

db.init();
await initializeWebsocketServer();

export const handleError: HandleServerError = ({ error, kind }) => {
	if (kind === 'unknown') console.error(error);
};
