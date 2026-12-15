# Live public data behind an icon (space weather as the first case)

A weather icon is a file today.
When the edition wants an icon to say something live (the Sun's flare activity, an aurora over the person's place), the data comes from a public feed, and the work is mostly reading the feed's own rules and cost before any code.
The first case, queue row 857 (a study, nothing built), measured NOAA's Space Weather Prediction Center and NASA's Solar Dynamics Observatory on 2026-12-15 between 02:34 and 02:46 UTC.
Re-measure before relying on a number: feeds move.

## Recipe

1. **Read the terms at the source and keep the text.** Fetch each terms page once, extract the text (strip scripts and tags), quote the sentence with the page's address and the date you read it. Search the text for: public domain or copyright, a credit line, endorsement, automated access, refresh advice, retry advice, a user agent or contact request, a key or account.
2. **Measure each feed 2 to 4 times, minutes apart, with a generic client name, in a container.** Save the headers beside the body (`curl -D`). Read `Last-Modified`, `ETag`, `Cache-Control`, `Content-Length`, `Content-Encoding`. Compare the feed's own timestamp with `Last-Modified`: they differ.
3. **Measure the wire, not only the file.** Ask once with `Accept-Encoding: gzip` and read `size_download` (the wire) against the decoded size.
4. **Test conditional requests.** Send the saved `ETag` as `If-None-Match` or the date as `If-Modified-Since`; a `304` with no body is what makes a short polling interval cheap. Do it immediately after a fetch, or the file will have changed and you will read a `200`.
5. **Take the cadence from two routes:** the headers' timestamps over your run, and a directory listing's file times if the host lists one.
6. **Write what a person sees when the data is old, held or missing** before any design of the picture: the last data kept and dated, the reason said in words (metered, offline, service not answering), nothing shown as live that is not.
7. **One fetcher, many readers.** A small user service on a timer writes a cache; widgets and the icon engine only read it (a widget runs in the shell's thread and never waits on a network; see [the weather widget from the machine's location](weather-from-location.md)).

## Measured facts, 2026-12-15 (NOAA SWPC, NASA SDO)

| Feed | Address | Size | Changes |
| --- | --- | --- | --- |
| OVATION aurora grid | `services.swpc.noaa.gov/json/ovation_aurora_latest.json` | 922,880 B, 157,770 B gzipped | every 3 to 8 minutes, a 30 to 90 minute forecast |
| Flare, latest event and class | `.../json/goes/primary/xray-flares-latest.json` | 451 B | every minute |
| Planetary K index | `.../products/noaa-planetary-k-index.json` | 4,321 B | file every minute, values every 3 hours, newest value hours old |
| Sun, SUVI 304 A | `.../images/animations/suvi/primary/304/latest.png` | 1,165,597 B, 1280x1280 opaque | frames every 4 minutes |
| Sun, SDO AIA 304 A | `sdo.gsfc.nasa.gov/assets/img/latest/latest_512_0304.jpg` | 56,674 B (256 is 14 KB, 1024 is 202 KB) | "every 15 minutes" by its page, 8 to 13 minutes measured |

- NOAA's feeds answered `304` to a conditional request, as did SDO's. No key, no account, no cookie in 32 responses.
- Terms: the NOAA pages defer to the National Weather Service's Disclaimer (public domain, no claim of ownership, no implied endorsement, no modified content presented as official; refresh advice, retry no faster than one minute; the contact that page names if blocked). SDO's rules page: not copyrighted, non-commercial use needs no authorisation, credit "Courtesy of NASA/SDO and the AIA, EVE, and HMI science teams."; its best-practice page asks for a fetch every 15 minutes at most and shows `wget -N`.

## A gridded forecast looked up without sending the place

The file is the same for everyone and has no parameter. The place is looked up in the downloaded grid on the computer.

- The OVATION grid is 360 longitudes (0 to 359, **east**, not -180 to 180) by 181 latitudes (-90 to 90), one degree, integers (0 to 29 in the sample), `[lon, lat, aurora]`.
- Nearest cell: round the latitude, `round(lon mod 360)`. Bilinear: four cells with the longitude wrapped at 360 and the latitude clamped to 90. At the public places tried the two readings differ by under one unit.
- The file states no unit. NOAA's own picture of the same run labels its scale "Probability of Aurora 10 % 50 % 90 %"; its page says viewing probability can be estimated by a linear relation to the intensity.
- The grid says nothing of darkness or cloud; the place's own sun and the weather source say those.
- Keep the grid as 65,160 bytes in the cache.

## Metered and offline

Follow NetworkManager's `Metered` (Qt's `QNetworkInformation::isMetered()` and GLib's `network-metered` read the same value). Hold every download while metered, say it once, keep the last data dated, resume by itself. Offline and service-down are said in words too ([defaults in a copied settings file](defaults-in-a-copied-settings-file.md) has the property's mapping and a stand-in NetworkManager for a rig).

## Traps

- **Symptom:** a terms page fetched from the agency's own address answers a redirect or a 404. **Cause:** `www.swpc.noaa.gov` moved to `www.spaceweather.gov` (301), and the disclaimer lives on the National Weather Service's site, linked from its footer. **Fix:** follow the footer's links, and say the host in the report. **Found by:** the redirect in the fetch tool and the footer's `href` list.
- **Symptom:** a directory listing says the newest image is six hours old while the image's headers say minutes. **Cause:** a cached or degraded listing (SDO's site carried a notice of a storage failure and answered in 5 to 13 seconds). **Fix:** read the file's own `Last-Modified` and the `times0304.txt` beside it, never the listing. **Found by:** the listing's date against the image's `Last-Modified`.
- **Symptom:** an image feed shows its date in the picture. **Cause:** the caption is burnt into the bottom rows and the picture is opaque on a black square. **Fix:** crop and mask before using it as a texture; take freshness from the caption's time, which ran 7 minutes behind the file's. **Found by:** looking at the picture (alpha extrema 255 everywhere).
- **Symptom:** the file's size differs between two fetches. **Cause:** the body changes by digits, and `curl --compressed` saves the decoded body while `size_download` is the wire. **Fix:** record both. **Found by:** 922,880 and 923,160 bytes against 157,770 bytes.
- **Symptom:** a conditional request returns `200`. **Cause:** the file changed between the fetch that gave the validator and the next. **Fix:** repeat at once with the new validator. **Found by:** a new `ETag` in the answer.
- **Symptom:** a longitude of -147 finds no cell. **Cause:** the grid's longitudes run 0 to 359. **Fix:** `lon mod 360`. **Found by:** the lookup of Fairbanks.
