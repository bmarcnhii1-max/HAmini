static NSString *const catalogTemplate=
 @"[{% for s in states %}{% set e=s.entity_id %}{% set d=device_id(e) %}"
 @"{% set n=(device_attr(d,'name_by_user') or device_attr(d,'name')) if d else none %}"
 @"{{ [e,d,n,area_name(e)] | to_json }}{% if not loop.last %},{% endif %}{% endfor %}]";
