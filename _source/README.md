# Treatment props

`tools/build_funnel.py` builds `zyke_status_lavage_funnel` from code: meshes (`tools/prop_mesh.py`), maps with
ImageMagick, CodeWalker XML (`tools/prop_xml.py`), `gtafiles convert`, and the result into `stream/` with
`zyke_status_props.ytyp`. `tools/preview_funnel.py` renders front, three-quarter, top and back views into
`_source/drafts/`.

The funnel: 153 mm across, 152 mm tall, rolled rim, a flat hang tab, printed marks at 100 to 400 ml, three air ribs and
a barbed spout for the tube. The origin is where the neck meets the cone (the fingers), mouth up +Z, so the tube end
sits at `PumpProps.tubeTop`. All see-through: the inner faces are their own geometry, drawn before the outer ones.
