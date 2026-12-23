# [Backstage](https://backstage.io)

This is your newly scaffolded Backstage App, Good Luck!

To start the app, run:

```sh
yarn install
yarn start
```

## Production configuration

When using `app-config.production.yaml`, provide these environment variables to
the backend process:

- `BACKSTAGE_BASE_URL`: the public URL used by browsers to access Backstage
- `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_USER`, and `POSTGRES_PASSWORD`
- `GITHUB_TOKEN` if GitHub integration is required

Do not use `localhost` for `BACKSTAGE_BASE_URL` in a deployment accessed from
another machine. The production config uses the same public URL for the app,
backend, and CORS origin so authentication and catalog API requests reach the
same Backstage instance.
