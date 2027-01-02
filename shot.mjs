import { chromium } from "playwright";
const P=[["APPLE","Fuji","예약 사과 3kg",32000],["APPLE","Yanggwang","양광",39000],["PEAR","Shingo","예약 배 5kg",42000],["PEACH","백도","백도 복숭아",36000],["CHERRY_TOMATO","대추방울토마토","대추방울토마토",18000]].map(([fruit_type,variety,product_name,base_price],i)=>({product_id:i+1,farm_id:1,fruit_type,variety,product_name,base_price,package_unit_kg:5,product_status:"ACTIVE",image_url:null,farm_name:"시험 농장",farm_region:"시흥",open_slot_count:1,min_open_slot_price:base_price}));
const m=String(new Date().getMonth()+1).padStart(2,"0");
const b=await chromium.launch(); 
for (const [n,w,h] of [["m",390,1100],["d",1200,1000]]) { const c=await b.newContext({viewport:{width:w,height:h},locale:"ko-KR"}); const p=await c.newPage(); p.on("pageerror",e=>console.log("ERR",e.message));
 await p.route("**/api/v1/**",r=>{const u=new URL(r.request().url()).pathname; const s=u.match(/products\/(\d+)\/slots/); let data=null; if(s) data=[{slot_id:+s[1],product_id:+s[1],confirmed_harvest_start:`2027-${m}-10`,confirmed_harvest_end:`2027-${m}-20`,confirmed_price:P[s[1]-1].base_price,confirmed_reservable_kg:100,available_kg:40+10*s[1],slot_status:"OPEN"}]; else if(u.endsWith("/products")) data=P; return r.fulfill({status:200,headers:{"access-control-allow-origin":"*","access-control-allow-headers":"*"},contentType:"application/json",body:JSON.stringify({data,message:"ok",error:null})});});
 const shot=k=>p.screenshot({path:`shots/${n}-${k}.jpg`,type:"jpeg",quality:50});
 await p.goto("http://localhost:5000/#/products"); await p.waitForTimeout(12000); await p.mouse.move(w/2,h/2); await p.mouse.wheel(0,n==="m"?1150:520); await p.waitForTimeout(3000); await shot("list");
 await p.goto("http://localhost:5000/#/"); await p.waitForTimeout(9000); await p.mouse.move(w/2,h/2); await p.mouse.wheel(0,n==="m"?3500:2250); await p.waitForTimeout(3000); await shot("home");
 await c.close(); }
await b.close();
