# Security Policy

## Supported versions

This is a personal project. Security fixes are applied to the `main` branch;
there are no maintained release branches.

## Reporting a vulnerability

Please do **not** open a public issue for a vulnerability.

Use GitHub's private vulnerability reporting in the repository's **Security**
tab. Include:

- affected version or commit;
- steps to reproduce;
- impact and any suggested fix;
- whether the issue involves authentication, RLS, RPCs or client data.

You should receive an acknowledgement within a few days. Please give a
reasonable amount of time to fix the issue before public disclosure.

## Scope

In scope:

- authentication and session handling;
- Supabase RLS policies, grants and `security definer` RPCs;
- authorization for client, coach and admin roles;
- data exposure through the API;
- secrets committed to the repository.

Out of scope:

- the demo/test Supabase project used for development;
- social engineering;
- denial of service against third-party infrastructure.

## Secrets

The app uses only the Supabase `anon`/publishable key. It must never contain a
`service_role`/secret key. If you find a secret in the repository, do not use
it: report it privately and rotate it if you own it.
