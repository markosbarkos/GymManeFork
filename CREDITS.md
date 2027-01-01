# Credits

## Exercise drawings

The moving exercise drawings in `assets/figure/` were made for this version of
GymMane. One body with a full skeleton is posed for every moment of a movement,
and the app draws only its outlines and muscle lines, again for every frame the
screen shows. The body itself is never shown.

- The body shape starts from the base mesh of
  [MakeHuman](https://github.com/makehumancommunity/makehuman), which its
  authors released under
  [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
- The look follows the drawings GymMane used before:
  [Workout Guide](https://github.com/bryllim/workout-guide) by
  [Bryl Lim](https://bryllim.com), which builds on pose artwork from
  [Everkinetic](https://github.com/everkinetic/data). Both are licensed under
  [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), so the new
  drawings are shared under that same license. The rest of the app is GPLv3.

`body.bin` holds the body, `gear.bin` the equipment and `moves.bin` the
movements. Every exercise in the catalogue names its movement in its `art:`
field, so several exercises can share one.

## Achievement pictures

25 pictures of the achievements were made by the owner of this version with
ChatGPT, after the figure of the exercise drawings. They are in
`docs/demo/awards/` and not in the app yet. The other 13 are exercise drawings
of the app.

## No-equipment exercises

The home exercises without equipment were picked and described from the public
exercise pages of the American Council on Exercise (ACE Exercise Library), the
American Academy of Orthopaedic Surgeons (OrthoInfo conditioning programs for
the hip, knee and spine), the NHS (strength, balance and flexibility
exercises), Mayo Clinic (core and back exercises) and Harvard Health
Publishing. The words are GymMane's own. None of these organisations is linked
to GymMane or endorses it.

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
The calories and macros of lamb, turkey breast, bacon and marinated artichokes
also come from the Canadian Nutrient File, 2026, replacing values that belonged
to other foods (lamb heart, sliced deli turkey, turkey bacon and plain boiled
artichokes). Gnocchi uses the average of 12 cooked potato gnocchi products on
[Open Food Facts](https://world.openfoodfacts.org) (Open Database License),
marked as approximate. GymMane is not made by or linked to Health Canada, the
USDA or Open Food Facts, and none of them endorses it.

## Fonts

Nunito, by the Nunito Project Authors, under the SIL Open Font License
(`assets/fonts/Nunito-OFL.txt`).

## Readiness score

The Ready to train card on Home only uses readings that arrive by themselves.

- **Sleep**: last night against the Canadian 24-Hour Movement Guidelines
  (CSEP): 9 to 11 hours at ages 5 to 13, 8 to 10 at 14 to 17, 7 to 9 at
  18 to 64 and 7 to 8 at 65 and over. For adults this matches the American
  Academy of Sleep Medicine and Sleep Research Society advice of 7 hours or
  more (Watson et al., 2015).
- **HRV and resting heart rate**: the average of the last 7 days (at least 3
  readings) against your own normal range from the 60 days before (at least
  14 readings). The normal range is that average plus or minus half a
  standard deviation, the smallest worthwhile change, with HRV on its natural
  log. This follows the Australian Institute of Sport best practice
  guidelines for resting heart rate and HRV in athletes (Bellenger et al.,
  2023) and the HRV-guided training studies (Kiviniemi et al., 2007;
  Vesterinen et al., 2016; Javaloyes et al., 2019), which lower the intensity
  when readings fall outside the normal range.
- **Training**: the same muscle recovery the Progress screen shows.

Each part scores 0 to 100 and the card shows the lowest: 67 and up is Train
hard, 34 to 66 Go easy and under 34 Rest today. Meeting the sleep guideline,
or staying inside your normal range, scores 80 to 100. Up to two hours under
the guideline, or up to half a standard deviation past the range, is Go easy.
More than that is Rest today. With fewer readings the card says how many
nights it still needs instead of a number. It is a training guide, not a
medical test.

## Ready meal recipes

The cooking temperatures in the ready meal steps are Health Canada's safe
internal cooking temperatures: 74 °C (165 °F) for chicken and turkey, 71 °C
(160 °F) for ground beef, 63 °C (145 °F) for a medium-rare steak and 70 °C
(158 °F) for fish. The USDA Food Safety and Inspection Service uses the same
numbers except for fish, where it allows 63 °C (145 °F), so the steps use the
higher Canadian one. Eggs are cooked until the white and yolk are firm, as
both advise. Neither agency is linked to GymMane or endorses it.

## Xiaomi sign-in and Mi Fitness data

The code that signs in to Xiaomi and reads Mi Fitness data
(`lib/services/xiaomi_cloud.dart`, `lib/services/xiaomi_entry.dart`,
`lib/services/xiaomi_health.dart`) was written for GymMane by following these
MIT-licensed projects:

- [Better Mi Fitness Sync](https://github.com/ilyasaftr/better-mi-fitness-sync):
  request signing, encryption and the data keys.
  Copyright (c) 2026 Ilyasa Fathur Rahman
- [Xiaomi Cloud Tokens Extractor](https://github.com/PiotrMachowski/Xiaomi-cloud-tokens-extractor):
  signing in on Xiaomi's own page.
  Copyright (c) 2020 Piotr Machowski
- [Xiaomi Health Connect Bridge](https://github.com/OhiyoX/xiaomi-health-connect-bridge):
  reading stress and steps.
  Copyright (c) 2026 OhiyoX
- [mifit](https://github.com/Jenwein/mifit): sealing each request with one RC4
  stream, asking with GET, finding the account's region, the daily sleep report,
  the sleep stage codes, and the test vectors checked against the Mi Fitness app.
  Copyright (c) 2026 Jenwein
- [Mi-Fitness-Sync](https://github.com/kevinkwee/Mi-Fitness-Sync): the Mi Fitness
  country to region table.
  Copyright (c) 2026 Michael Elian Kevin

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

Starting the sign-in wait before Xiaomi's page opens, and sending the browser
the web page instead of JSON, follows the notes on Xiaomi error 70036 in
[xiaomi-central-hub-gateway-cli](https://github.com/eyaeya/xiaomi-central-hub-gateway-cli)
(GPL-3.0, the same license as GymMane). No code was copied from it.

Finishing the sign-in with the page's own cookies, and asking for Xiaomi's
confirm page only when Xiaomi refuses them, follows the tests written up in
[mi-health-mcp](https://github.com/Zhou-Ruichen/mi-health-mcp) and the pass
token notes in [mihealth-api](https://github.com/kmizmal/mihealth-api) (both
GPL-3.0). No code was copied from them.

GymMane is not made by or linked to Xiaomi.
