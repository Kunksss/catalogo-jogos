// Testes das regras do Firestore no emulador local (projeto demo, sem
// credenciais). Usuário A = "alice", usuário B = "bruno".
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, setDoc } from 'firebase/firestore';

let env;
const jogo = (ownerId) => ({
  titulo: 'Hades',
  plataforma: 'PC',
  status: 'zerado',
  descricao: '',
  capaUrl: null,
  precoMinimo: 9.99,
  ownerId,
  atualizadoEm: 1764633600000,
});

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-catalogo',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8') },
  });
});
beforeEach(() => env.clearFirestore());
after(() => env.cleanup());

const db = (uid) => env.authenticatedContext(uid).firestore();

test('PERMITIDA: A cria, lê, atualiza e remove o próprio jogo', async () => {
  const ref = doc(db('alice'), 'users/alice/jogos/j1');
  await assertSucceeds(setDoc(ref, jogo('alice')));
  await assertSucceeds(getDoc(ref));
  await assertSucceeds(setDoc(ref, { ...jogo('alice'), status: 'jogando' }));
  await assertSucceeds(deleteDoc(ref));
});

test('NEGADA: B tenta ler o jogo de A', async () => {
  await env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), 'users/alice/jogos/j1'), jogo('alice')),
  );
  await assertFails(getDoc(doc(db('bruno'), 'users/alice/jogos/j1')));
});

test('NEGADA: B tenta gravar na coleção de A', async () => {
  await assertFails(
    setDoc(doc(db('bruno'), 'users/alice/jogos/j2'), jogo('alice')),
  );
});

test('NEGADA: B tenta apagar o jogo de A', async () => {
  await env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), 'users/alice/jogos/j1'), jogo('alice')),
  );
  await assertFails(deleteDoc(doc(db('bruno'), 'users/alice/jogos/j1')));
});

test('NEGADA: visitante sem login não lê nada', async () => {
  const anon = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(anon, 'users/alice/jogos/j1')));
});

test('NEGADA: A grava documento com ownerId de outro usuário', async () => {
  await assertFails(
    setDoc(doc(db('alice'), 'users/alice/jogos/j3'), jogo('bruno')),
  );
});

test('NEGADA: status fora da lista permitida', async () => {
  await assertFails(
    setDoc(doc(db('alice'), 'users/alice/jogos/j4'), {
      ...jogo('alice'),
      status: 'hackeado',
    }),
  );
});
