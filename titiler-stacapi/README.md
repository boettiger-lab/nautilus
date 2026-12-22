# titiler-stacapi

Mosaic tiles from an Earth Search STAC API search, at
`https://titiler-stac.nrp-nautilus.io`. A tile URL names a collection, a date
window and a filter instead of a scene; the server searches Earth Search for
the scenes under the tile and mosaics them. Requests go through the shared tile
cache in `../titiler` (`cache.yaml`), which keeps mosaic tiles for a day.

Deploy with `kubectl apply -k titiler-stacapi` from the repository root. The
cache's `nginx.conf` in `../titiler` routes this host to the `titiler-stacapi`
Service.

## Tile URLs

Sentinel-2 L2A, June 2019, scenes under 40% cloud. Cloud pixels (scene
classification classes 3, 8, 9 and 10) fall through to the next scene.

True colour:

```
https://titiler-stac.nrp-nautilus.io/collections/sentinel-2-l2a/tiles/WebMercatorQuad/{z}/{x}/{y}.png
  ?datetime=2019-06-01T00:00:00Z/2019-06-30T23:59:59Z
  &filter=eo:cloud_cover<40
  &assets=visual&assets=scl
  &expression=b1;b2;b3;where(b4==3,1,where(b4==8,1,where(b4==9,1,where(b4==10,1,0))))
  &pixel_selection=lastbandlow
  &rescale=0,255
```

NDVI:

```
https://titiler-stac.nrp-nautilus.io/collections/sentinel-2-l2a/tiles/WebMercatorQuad/{z}/{x}/{y}.png
  ?datetime=2019-06-01T00:00:00Z/2019-06-30T23:59:59Z
  &filter=eo:cloud_cover<40
  &assets=red&assets=nir&assets=scl
  &expression=(b2-b1)/(b2+b1);where(b3==3,1,where(b3==8,1,where(b3==9,1,where(b3==10,1,0))))
  &pixel_selection=lastbandlow
  &rescale=-0.1,0.8&colormap_name=rdylgn
```

URL-encode the query values (`<`, `;`, `+`, `(`, `)`, `=`).

## How the cloud mask works

An expression cannot mask a pixel: rio-tiler builds the output mask only from
the nodata masks of the input bands. Instead, the expression's last band is a
cloud flag (1 for cloud, 0 for clear), and `pixel_selection=lastbandlow` takes
each pixel from the scene whose last band is lowest, then drops that band from
the output. A clear pixel therefore replaces a cloudy one, and among clear
scenes the first returned by the search is kept. This reads every scene under
the tile rather than stopping at the first.

## Limits found in 2.3.1

- **No `sortby`.** Any `sortby` value returns a 500 error (`unhashable type:
  'list'`): the search cache cannot hash the parsed list. Scenes come in
  Earth Search's default order. Reported upstream as
  [developmentseed/titiler-stacapi#156](https://github.com/developmentseed/titiler-stacapi/issues/156).
- **Band indices, not asset names, in expressions.** `nir` or `nir_b1` gives
  "Invalid band/asset name"; bands are numbered `b1`, `b2`, … in the order the
  `assets` are listed.
- **Low zoom is slow.** A tile at zoom 9 or below searches many scenes and
  reads every one (8–12 s uncached at z7–z9). Before the page size was raised
  to 100, those searches spanned several pages and failed with a 414 from
  Earth Search. A mosaic minzoom of 9 or 10 keeps tiles fast.
- Thin cloud and haze at cloud edges that the scene classification labels
  otherwise (for example class 7, unclassified) are not masked.
