const fs = require('fs');
function analyse(file) {
 const data=JSON.parse(fs.readFileSync(file,'utf8'));let flight=false, handoff=-1,land=-1,rest=-1,stable=0;
 for(const r of data.physics){if(r.flying)flight=true;if(flight&&!r.flying&&handoff<0)handoff=r.step;if(handoff>=0&&r.floor_contact&&land<0)land=r.step;
 if(land>=0&&r.max_linear_m_s<.05&&r.max_angular_rad_s<.1)stable++;else stable=0;if(stable>=30&&rest<0)rest=r.step;}
 const result={file,floor_top_m:data.floor_top_m,vertices:data.vertices,handoff_step:handoff,landing_step:land,rest_step:rest,settle_s:(rest-handoff)/60,feet:{},frames:{},physics_samples:data.physics.length,render_samples:data.render.length};
 for(const stream of ['physics','render']){
 const rows=data[stream].filter(r=>r.step>=land&&r.step<=rest);if(!rows.length)continue;
 result[stream]={};for(const side of ['L','R']){const peak=rows.reduce((a,b)=>a[side].depth_m>b[side].depth_m?a:b);result[stream][side]={peak_m:peak[side].depth_m,peak_step:peak.step,peak_frame:peak.frame,rest_m:rows.at(-1)[side].depth_m,rest_frame:rows.at(-1).frame};}
 result[stream].rest_torso_vertical=rows.at(-1).torso_vertical;
 }
 return result;
}
const output=process.argv.slice(2).map(analyse);console.log(JSON.stringify(output,null,2));
