# GitHub OAuth app for Backstage sign-in

1. GitHub → Settings → Developer settings → OAuth Apps → **New OAuth App**
2. Homepage URL: `http://localhost:3000`
3. Authorization callback URL: `http://localhost:7007/api/auth/github/handler/frame`
4. Create, then **Generate a new client secret**
5. Run `scripts/01-configure.sh` and paste the client ID and secret (stored in `~/.config/aice/env`)

Sign-in resolves your GitHub username to the catalog `User` entity with the same name
(`aice-backstage/catalog/org.yaml` contains `vrabbi`). Add more users there if co-presenters will sign in.
