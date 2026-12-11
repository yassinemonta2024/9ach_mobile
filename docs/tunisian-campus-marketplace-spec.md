# Spec: Tunisian campus selection and marketplace filtering

## Objective

Let students select a real Tunisian higher-education institution from a
searchable, offline catalogue instead of entering a free-form value. Make that
institution visible on their profile and use it to filter marketplace listings
by the selected institution. The profile editor will become a structured,
mobile-first form with study and public-profile details.

The initial catalogue will cover public universities, their major faculties and
schools, and ISET campuses. It will deliberately exclude private institutions
until their inclusion and source of truth are agreed.

## User experience

- Registration and profile editing use the same searchable institution picker;
  users select a result and cannot type an arbitrary campus name.
- The profile editor groups identity, study details and public information,
  with clear privacy notes and validation.
- The home feed provides `All institutions`, `My institution`, and a searchable
  institution filter. Selecting one shows matching listings and a clear empty
  state.
- New listings inherit the seller's selected institution. Existing listings
  remain visible under `All institutions` and are not incorrectly attributed.

## Data model

- Add a stable `institutionId` alongside the display label to profiles and new
  listings. IDs, not translated labels, are used for filtering.
- Profile fields proposed for this phase: institution, study field, study level
  or year, and an optional short bio. No telephone number, date of birth, or
  precise location is collected.
- `institutionId` is optional for existing documents while the app transitions;
  new or edited profiles require a selection.

## Commands

- Analyze: `flutter analyze`
- Tests: `flutter test`
- Android build: `cd android; .\\gradlew.bat assembleDebug`

## Project structure

- `lib/data/` holds the versioned local institution catalogue.
- `lib/models/` holds institution and profile/listing data contracts.
- `lib/features/auth/` and `lib/features/profile/` share a picker UI.
- `lib/features/home/` owns visible filter controls.
- `test/` mirrors models, services and widget behavior.

## Testing strategy

- Unit tests prove catalogue IDs are unique and picker queries return expected
  institutions.
- Model/service tests prove profile/listing persistence and exact-institution
  filtering.
- Widget tests prove the selection-only picker, profile save path, filter
  state, and empty state.

## Boundaries

- Always: preserve existing profiles/listings, run analysis and tests, use
  accessible labels and responsive controls.
- Ask first: add private institutions, collect contact information, add GPS or
  alter Firestore security rules.
- Never: expose private profile information or invent institutions without a
  documented source.

## Success criteria

- Students can search and select a real institution during registration and
  profile editing without free-text campus entry.
- The catalogue covers at least the public university network and major
  institution-level campuses; it is maintained locally rather than depending
  on an unauthenticated third-party API at runtime.
- Listings can be filtered by an exact selected institution; `All` remains the
  safe default and legacy listings continue to appear there.
- The profile editor provides structured study details and optional bio with
  validation and clear public/private scope.
- Existing tests, new coverage, analysis, and an Android build pass.

## Open questions requiring approval

1. Should the first release include **only public institutions** (recommended),
   or also private universities and institutes?
2. Are `study level/year` and an optional 160-character public bio the profile
   additions you want? The alternative is a larger profile with private contact
   preferences, which needs separate privacy decisions.
3. Is exact-institution matching sufficient for “nearby” in this release
   (recommended)? Actual geographic radius filtering needs campus coordinates
   and user location permission.
