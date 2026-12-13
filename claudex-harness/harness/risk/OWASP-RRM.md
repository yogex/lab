# OWASP risk rating: factors and options

Used by `scripts/risk.sh` and the `claudex-risk` workflow. Source: https://community.owasp.org/OWASP_Risk_Rating_Methodology. The option tables below were written from memory of that page and have not been checked against it in this repository; compare them with the source before relying on a score. A rater scores each of the 16 factors with an integer from 0 to 9. The script does all arithmetic (see `scripts/risk.sh` and DESIGN.md).

The examples are generic. A project may add its own in a file named by `risk.examples` in its config.

## Likelihood: threat agent

| Factor | Options (score) | Example |
|---|---|---|
| `skill`: how skilled is the attacker | no technical skills (1), some technical skills (3), advanced computer user (5), network and programming skills (6), security penetration skills (9) | Reading another user's record by changing an id in the URL needs little skill (3) |
| `motive`: how motivated | low or no reward (1), possible reward (4), high reward (9) | Stored credentials or payment data: high reward (9) |
| `opportunity`: what access or resources are needed | full access or expensive resources (0), special access or resources (4), some access or resources (7), no access or resources (9) | A public endpoint with no sign-in: none needed (9) |
| `size`: who the threat agents are | developers or system administrators (2), intranet users (4), partners (5), authenticated users (6), anonymous internet users (9) | Any registered user can reach it (6) |

## Likelihood: vulnerability

| Factor | Options (score) | Example |
|---|---|---|
| `discovery`: how easy to find | practically impossible (1), difficult (3), easy (7), automated tools available (9) | An unauthenticated route found by a crawler (9) |
| `exploit`: how easy to exploit | theoretical (1), difficult (3), easy (5), automated tools available (9) | A request that any client can replay (5) |
| `awareness`: how well known | unknown (1), hidden (4), obvious (6), public knowledge (9) | A classic access-control mistake in a public framework (9) |
| `detection`: how likely it is caught | active detection in the application (1), logged and reviewed (3), logged without review (8), not logged (9) | Requests logged but nobody reads them (8) |

## Impact: technical

| Factor | Options (score) | Example |
|---|---|---|
| `confidentiality`: loss of confidentiality | minimal non-sensitive data disclosed (2), minimal critical data or extensive non-sensitive data (6), extensive critical data (7), all data (9) | Another user's records readable: extensive critical data (7) |
| `integrity`: loss of integrity | minimal slightly corrupt data (1), minimal seriously corrupt data (3), extensive slightly corrupt data (5), extensive seriously corrupt data (7), all data totally corrupt (9) | An attacker edits other users' records (7) |
| `availability`: loss of availability | minimal secondary services interrupted (1), minimal primary or extensive secondary services interrupted (5), extensive primary services interrupted (7), all services completely lost (9) | A request that locks the app for everyone (7) |
| `accountability`: are the attacker's actions traceable | fully traceable (1), possibly traceable (7), completely anonymous (9) | Actions without a signed-in user are not attributable (9) |

## Impact: business

| Factor | Options (score) | Example |
|---|---|---|
| `financial`: financial damage | less than the cost to fix the vulnerability (1), minor effect on annual profit (3), significant effect on annual profit (7), bankruptcy (9) | Payment data exposed (7) |
| `reputation`: reputation damage | minimal damage (1), loss of major accounts (4), loss of goodwill (5), brand damage (9) | Users see each other's data (5) |
| `noncompliance`: how much it breaks rules or law | minor violation (2), clear violation (5), high-profile violation (7) | Personal data shown to the wrong person (5) |
| `privacy`: how many people's personal data | one individual (3), hundreds of people (5), thousands of people (7), millions of people (9) | All users' account data readable (7) |

## Data classes

Each rater also lists the kinds of data the feature touches, from: `credential`, `otp`, `encryption`, `secret`, `personal`, `payment`. The project's rule (`risk.harden_if_any.data_classes`) says which turn HARDEN on.

## Result

Likelihood is the mean of the 8 likelihood scores. Technical impact and business impact are the means of their 4 scores. Impact is the higher of the two. LOW is below 3, MEDIUM is 3 to below 6, HIGH is 6 and over. Severity comes from the OWASP matrix:

| Impact \ Likelihood | LOW | MEDIUM | HIGH |
|---|---|---|---|
| LOW | Note | Low | Medium |
| MEDIUM | Low | Medium | High |
| HIGH | Medium | High | Critical |
