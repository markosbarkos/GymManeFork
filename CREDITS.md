# Credits

## Exercise illustrations

The exercise art in `assets/art/` comes from
[Workout Guide](https://github.com/bryllim/workout-guide) by
[Bryl Lim](https://bryllim.com), which builds on pose artwork from
[Everkinetic](https://github.com/everkinetic/data).

Both are licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), and GymMane's
copy stays under that same license — the rest of the app is GPLv3.

**Changes made.** Each Workout Guide frame is a 512 × 512 SVG holding a single
`<path>`. That path data was lifted into one plain-text file per exercise —
three lines, one per frame — so the app draws it with `path_drawing` and tints
it with the current theme instead of shipping a fixed-colour image. The
geometry is untouched.

Every exercise in the catalogue names the illustration it uses in its `art:`
field, and the files under `assets/art/` are named after the Workout Guide
exercise they come from, so any frame can be traced back to its original.
Several exercises share one illustration when they are the same movement done
with different equipment.

**Taken straight from Everkinetic.** 88 illustrations that Workout Guide does
not use come directly from the Everkinetic `dist/svg/` drawings: each
exercise's two poses (`NNNN-relaxation.svg` and `NNNN-tension.svg`) were
rasterized, cropped to the same box so they stay aligned, recoloured for
monochrome display and vector-traced with potrace into a single path per pose,
the same treatment Workout Guide gives its Everkinetic frames. Those files hold
two lines instead of three.

**From Open Exercise Art.** `reverse-pec-deck` and `bayesian-cable-curl` start from
single drawings of [Open Exercise Art](https://github.com/AlexMollard/Open-Exercise-Art)
by Alex Mollard, under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/):
`reverse-pec-deck.svg` and `one-arm-cable-curl.svg`. The other two frames of each were made
by moving the arms and the machine parts of that same drawing; the body and the line weight
are unchanged.

## Vitamins and minerals in the food list

The vitamin and mineral values in `assets/data/foods.tsv` come from two
national food composition databases:

- [Canadian Nutrient File, 2026](https://open.canada.ca/data/en/dataset/1b6139bd-ed7e-4043-bc28-ff00e10f3109),
  Health Canada. Contains information licensed under the
  [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada).
  One food (puffed rice) uses the Canadian Nutrient File, Health Canada, 2015,
  because the 2026 edition no longer lists it.
- USDA National Nutrient Database for Standard Reference, Release 28, U.S.
  Department of Agriculture, Agricultural Research Service. Public domain. It
  fills values the Canadian file leaves blank, and gives the values for the few
  foods whose calories and macros match a USDA entry better.

A value neither database has is left blank and the app treats it as unknown.
GymMane is not made by or linked to Health Canada or the USDA, and neither
endorses it.

## Fonts

Nunito, by the Nunito Project Authors, under the SIL Open Font License
(`assets/fonts/Nunito-OFL.txt`).

## Widget icons

The footprints and moon-stars icons drawn by the steps and sleep home screen
widgets (`android/app/src/main/res/drawable/ic_band_*.xml`) are paths from
[Phosphor Icons](https://github.com/phosphor-icons/core), MIT License,
Copyright (c) 2023 Phosphor Icons. The app shows the same icons through the
`phosphoricons_flutter` package.

## Xiaomi sign-in and Mi Fitness data

The code that signs in to Xiaomi and reads Mi Fitness data
(`lib/services/xiaomi_cloud.dart`, `lib/services/xiaomi_health.dart`) was
written for GymMane by following these MIT-licensed projects:

- [Better Mi Fitness Sync](https://github.com/ilyasaftr/better-mi-fitness-sync):
  request signing, encryption and the data keys.
  Copyright (c) 2026 Ilyasa Fathur Rahman
- [Xiaomi Cloud Tokens Extractor](https://github.com/PiotrMachowski/Xiaomi-cloud-tokens-extractor):
  signing in on Xiaomi's own page.
  Copyright (c) 2020 Piotr Machowski
- [Xiaomi Health Connect Bridge](https://github.com/OhiyoX/xiaomi-health-connect-bridge):
  reading stress and steps.
  Copyright (c) 2026 OhiyoX

> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

GymMane is not made by or linked to Xiaomi.
