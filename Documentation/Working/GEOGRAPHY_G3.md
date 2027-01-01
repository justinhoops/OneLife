# G3 — Regional career opportunities

All 30 cities have a lead occupation and a short list of related roles. Select a city in Custom Life to see its lead role and career track. In Career, open Find or change jobs to see the local industries, roles and hiring chances. The weights are fictional gameplay settings.

## Search and employment

- Current residence determines demand. Searching with only a track targets the first matching local role, then the existing catalog default. Explicit occupation choices always take priority. A failed search leaves the choice intact.
- The lead role uses +14 hiring points and related roles use +8 in place of the general local adjustment of −6, 0 or +6. Other roles keep the general adjustment. The economy, credentials, performance, education and talent still matter. The displayed lift is the difference after clamping both estimates to 20–90%.
- The preview and search share the same calculation. Resolving a search consumes one career roll. Choosing a field, inspecting a role and changing the residence model consume none.
- Existing ordinary and part-time workers in matching occupations have up to two points less annual layoff risk for the lead role or one point less for a related role. The adjustment cannot eliminate a positive risk. G2 continues to determine pay.
- Actor is freelance work with background, supporting and lead roles. Engineer is office work with junior, project and principal ranks. Washington, DC office administrator hires join a government workplace that counts toward the existing public service requirement. All other political requirements still apply.

## Special careers

Performance careers in Atlanta, Las Vegas, Los Angeles, Nashville, New Orleans and New York City get up to ten extra percentage points on the annual momentum roll. Entrepreneurship gets the same benefit in Austin, Portland and San Francisco. Existing entry requirements, project revenue and venture outcomes are separate. Taking an acting job does not grant the special performance career.

## Compatibility

The world snapshot carries the hiring market. No new save fields or random streams are required. Legacy and unlocated lives retain their previous hiring behavior. Actor and Engineer use the existing occupation field. G4 covers player relocation and G5 covers elections.

## Verification

The focused simulator run passed 91 model tests and four UI tests. Coverage includes the 30 city markets across all 18 occupations, paired seeded searches, special career rolls, the Los Angeles birthplace and jobs previews, career decisions and the household ledger.

The standalone three-run Release host check missed the recorded relative performance limits for JSON save and load. Alternating the previous G2 binary with G3 on the same host for three runs each passed the comparison. Median p95 times in milliseconds were 3.64 vs 3.42 for save, 2.48 vs 2.38 for load and 0.378 vs 0.384 for Age Up. Both met the absolute budgets. The repository baseline remains unchanged.
