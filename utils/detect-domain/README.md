# Detect Domain

Extract URL components without network access. The package-cache actions
invoke this action to detect the root domain.

## Usage

```yaml
steps:
  - id: domain
    uses: your-org/forgejo-actions/utils/detect-domain@v1
    with:
      server_url: https://forge.example.com:8443/path
  - shell: bash
    env:
      ROOT_DOMAIN: ${{ steps.domain.outputs.root_domain }}
    run: echo "$ROOT_DOMAIN"
```

## Inputs

| Name | Description | Required | Default |
| --- | --- | :---: | --- |
| `server_url` | HTTP or HTTPS URL, or hostname, to parse | No | `${{ github.server_url }}` |

## Outputs

| Name | Description | Example |
| --- | --- | --- |
| `protocol` | `http` or `https`; empty if no scheme was supplied | `https` |
| `domain` | Full lowercase hostname, excluding brackets and port | `forge.example.com` |
| `root_domain` | Last two hostname labels, or the whole single-label hostname or IP address | `example.com` |
| `subdomain` | Labels before `root_domain`, or empty | `forge` |
| `port` | Explicit port, or empty | `8443` |

Paths, queries, fragments, and URL user information are ignored. Invalid
hostnames, unsupported schemes, and invalid ports fail the action. IPv6
addresses must be bracketed; IPv4-embedded IPv6 addresses are not supported.
Root-domain detection is a last-two-label
heuristic, **not** a public-suffix lookup: for `forge.example.co.uk`, the root
is `co.uk` and the subdomain is `forge.example`. Set `PKG_CACHE` explicitly
when this heuristic does not identify the intended cache domain.
