string html_escape(string s) {
	s = replace_string(s, "&", "&amp;");
	s = replace_string(s, "<", "&lt;");
	s = replace_string(s, ">", "&gt;");
	s = replace_string(s, "\"", "&quot;");
	s = replace_string(s, "'", "&#39;");
	return s;
}

string json_escape(string s) {
	s = replace_string(s, "\\", "\\\\");
	s = replace_string(s, "\"", "\\\"");
	s = replace_string(s, "</", "<\\/");
	s = replace_string(s, "\r", "");
	s = replace_string(s, "\n", "");
	return s;
}

string commaify(int n) {
	return to_string(n, "%,d");
}

// Item amount hover tooltip
string create_cool_tooltip(item it) {
	buffer tip;
	
	int inv = item_amount(it);
	int eq = equipped_amount(it);
	int cl = closet_amount(it);
	int st = storage_amount(it);
	int sh = shop_amount(it);
	int dc = display_amount(it);

	if (inv > 0) { tip.append("Inventory: " + commaify(inv)); }
	if (eq > 0) { if (tip.length() > 0) tip.append(" | "); tip.append("Equipped: " + commaify(eq)); }
	if (cl > 0) { if (tip.length() > 0) tip.append(" | "); tip.append("Closet: " + commaify(cl)); }
	if (st > 0) { if (tip.length() > 0) tip.append(" | "); tip.append("Hagnk's: " + commaify(st)); }
	if (sh > 0) { if (tip.length() > 0) tip.append(" | "); tip.append("Mall store: " + commaify(sh)); }
	if (dc > 0) { if (tip.length() > 0) tip.append(" | "); tip.append("Display case: " + commaify(dc)); }

	if (tip.length() == 0) {
		return "available_amount() = 0";
	}
	return "available_amount() | " + tip.to_string();
}

// item ID, owned count, mall price, tab links
string create_header(item it, int item_id) {
	int owned = available_amount(it);
	string owned_tip = html_escape(create_cool_tooltip(it));
	boolean tradeable = is_tradeable(it);

	string item_name = it.name;
	string mall_url = "/mall.php?didadv=1&pudnuggler=" + url_encode("\"" + item_name + "\"")
		+ "&category=allitems&sortresultsby=price&max_price=0&x_cheapest=0";
	string pg_url = "https://" + "pricegun.loathers.net/item/" + item_id;
	
	int mprice = tradeable ? mall_price(it) : 0;

	buffer b;
	b.append("<br><font size=\"1\">");
	b.append("Item ID: " + item_id);
	b.append(" &bull; <span title=\"" + owned_tip + "\">Owned: <b id=\"km-owned-val\">" + commaify(owned) + "</b></span>");
	if (tradeable) {
		b.append("<br><a target=\"mainpane\" href=\"" + mall_url + "\" title=\"Search exact item in the Mall\">Mall Price: ");
		if (mprice > 0) {
			b.append(commaify(mprice) + " Meat");
		} else {
			b.append("none");
		}
		b.append("</a>");
		b.append("<br>Pricegun: <span id=\"km-pg-val\">...</span> &bull; <span id=\"km-pg-spd\">...</span>");
		b.append("<br><a href=\"#\" id=\"km-pg-toggle\">[show graph]</a> ");
		b.append("<a href=\"#\" id=\"km-mall-toggle\">[mall listings]</a> ");
		b.append("<a href=\"" + pg_url + "\" target=\"_blank\" rel=\"noopener\">[pricegun]</a>");
	}
	b.append("</font>");
	return b.to_string();
}

// Widget
string build_graph_widget(int item_id) {
	buffer b;
	b.append("\n<div id=\"km-pg-wrap\" style=\"display:none;margin:6px auto;max-width:420px;\">");
	b.append("<table border=\"1\" cellpadding=\"0\" cellspacing=\"0\" width=\"100%\" bgcolor=\"#ffffff\" style=\"border-collapse:collapse;border-color:blue;font-size:11px;\">");
	b.append("<tr><td bgcolor=\"blue\" style=\"color:#ffffff;padding:2px 6px;font-weight:bold;\">");
	b.append("<span id=\"km-pg-title\">Pricegun History</span>");
	b.append("<span style=\"float:right;font-weight:normal;font-size:10px;\">");
	b.append("<a href=\"#\" id=\"km-pg-mode-hist\" style=\"color:#ffffff;text-decoration:underline;\">[14d]</a> ");
	b.append("<a href=\"#\" id=\"km-pg-mode-30d\" style=\"color:#cccccc;text-decoration:none;\">[30d]</a> ");
	b.append("<a href=\"#\" id=\"km-pg-mode-sales\" style=\"color:#cccccc;text-decoration:none;\">[sales]</a> ");
	b.append("<a href=\"#\" id=\"km-pg-close\" style=\"color:#ffffff;text-decoration:none;\">[x]</a>");
	b.append("</span></td></tr>");
	b.append("<tr><td id=\"km-pg-readout\" bgcolor=\"#f4f4f4\" style=\"padding:3px 6px;font-size:10px;color:#333333;border-bottom:1px solid #cccccc;\">Loading Pricegun data...</td></tr>");
	b.append("<tr><td id=\"km-pg-chart\" style=\"padding:4px 4px 2px 4px;text-align:center;\"></td></tr>");
	b.append("<tr><td id=\"km-pg-footer\" bgcolor=\"#fafafa\" style=\"padding:3px 6px;font-size:10px;color:#555555;border-top:1px solid #dddddd;\"></td></tr>");
	b.append("</table></div>\n");

	b.append("<script>(function(){\n");
	b.append("var ITEM_ID=" + item_id + ";\n");
	b.append("var PG_HOST='https://'+'pricegun.loathers.net';\n");
	b.append("var valEl=document.getElementById('km-pg-val');\n");
	b.append("var spdEl=document.getElementById('km-pg-spd');\n");
	b.append("var toggleEl=document.getElementById('km-pg-toggle');\n");
	b.append("var wrapEl=document.getElementById('km-pg-wrap');\n");
	b.append("var titleEl=document.getElementById('km-pg-title');\n");
	b.append("var readoutEl=document.getElementById('km-pg-readout');\n");
	b.append("var chartEl=document.getElementById('km-pg-chart');\n");
	b.append("var footerEl=document.getElementById('km-pg-footer');\n");
	b.append("var btnHist=document.getElementById('km-pg-mode-hist');\n");
	b.append("var btn30d=document.getElementById('km-pg-mode-30d');\n");
	b.append("var btnSales=document.getElementById('km-pg-mode-sales');\n");
	b.append("var btnClose=document.getElementById('km-pg-close');\n");
	b.append("var pgState={loaded:false,ok:false,reason:'',mode:'hist',val:0,vol:0,hist:[],sales:[],hist30:null,hist30State:'idle',hist30Reason:'',hist30Vol:0};\n");
	b.append("\n");

	b.append("function fmtNum(n){ return String(Math.round(Number(n)||0)).replace(/\\B(?=(\\d{3})+(?!\\d))/g,','); }\n");
	b.append("function fmtShort(n){\n");
	b.append("  var v=Number(n)||0, a=Math.abs(v), s=v<0?'-':'';\n");
	b.append("  if(a>=1e9) return s+(a/1e9).toFixed(2)+'B';\n");
	b.append("  if(a>=1e6) return s+(a/1e6).toFixed(2)+'M';\n");
	b.append("  if(a>=1e3) return s+(a/1e3).toFixed(1)+'k';\n");
	b.append("  return s+String(Math.round(a));\n");
	b.append("}\n");

	b.append("function parseDec(v){\n");
	b.append("  if(v && typeof v==='object' && v.__decimal__!==undefined) return parseFloat(v.__decimal__)||0;\n");
	b.append("  return parseFloat(v)||0;\n");
	b.append("}\n");
	
	b.append("function syncModeButtons(){\n");
	b.append("  var m=pgState.mode;\n");
	b.append("  btnHist.style.color=(m==='hist')?'#ffffff':'#cccccc';\n");
	b.append("  btnHist.style.textDecoration=(m==='hist')?'underline':'none';\n");
	b.append("  if(btn30d){\n");
	b.append("    btn30d.style.color=(m==='30d')?'#ffffff':'#cccccc';\n");
	b.append("    btn30d.style.textDecoration=(m==='30d')?'underline':'none';\n");
	b.append("  }\n");
	b.append("  btnSales.style.color=(m==='sales')?'#ffffff':'#cccccc';\n");
	b.append("  btnSales.style.textDecoration=(m==='sales')?'underline':'none';\n");
	b.append("  titleEl.textContent=(m==='30d')?'Pricegun History (30d)':((m==='sales')?'Pricegun Recent Sales':'Pricegun History (14d)');\n");
	b.append("}\n");

	b.append("\n");

	b.append("function load30d(){\n");
	b.append("  if(pgState.hist30State==='loading' || pgState.hist30State==='ok') return;\n");
	b.append("  pgState.hist30State='loading';\n");
	b.append("  pgState.hist30Reason='';\n");
	b.append("  var cands=['history=30','history=month','history=M'];\n");
	b.append("  var cached='';\n");
	b.append("  try{ cached=localStorage.getItem('km_pg_30d_param')||''; }catch(e){}\n");
	b.append("  var probes=[];\n");
	b.append("  if(cached && cands.indexOf(cached)!==-1) probes.push(cached);\n");
	b.append("  for(var ci=0;ci<cands.length;ci++){ if(probes.indexOf(cands[ci])===-1) probes.push(cands[ci]); }\n");
	b.append("  var bestHist=null, lastErr='';\n");
	b.append("  function sumVol(arr){\n");
	b.append("    var s=0; for(var i=0;i<arr.length;i++){ s+=(parseInt(arr[i].volume,10)||0); } return s;\n");
	b.append("  }\n");

	b.append("  function tryNext(idx){\n");
	b.append("    if(idx>=probes.length){\n");
	b.append("      if(bestHist && bestHist.length>0){\n");
	b.append("        pgState.hist30=bestHist;\n");
	b.append("        pgState.hist30Vol=sumVol(bestHist);\n");
	b.append("        pgState.hist30State='fallback';\n");
	b.append("      } else if(pgState.hist && pgState.hist.length>0){\n");
	b.append("        pgState.hist30=pgState.hist;\n");
	b.append("        pgState.hist30Vol=sumVol(pgState.hist);\n");
	b.append("        pgState.hist30State='fallback';\n");
	b.append("      } else {\n");
	b.append("        pgState.hist30State='err';\n");
	b.append("        pgState.hist30Reason=lastErr||'No 30-day history returned.';\n");
	b.append("      }\n");
	b.append("      if(wrapEl.style.display==='block' && pgState.mode==='30d') renderChart();\n");
	b.append("      return;\n");
	b.append("    }\n");
	
	b.append("    var q=probes[idx];\n");
	b.append("    fetch(PG_HOST+'/api/'+ITEM_ID+'?'+q).then(function(r){\n");
	b.append("      return r.text().then(function(txt){\n");
	b.append("        var data=null; try{data=JSON.parse(txt);}catch(e){}\n");
	b.append("        if(r.ok && data && Array.isArray(data.history)){\n");
	b.append("          if(!bestHist || data.history.length>bestHist.length){ bestHist=data.history; }\n");
	b.append("          if(data.history.length>15){\n");
	b.append("            try{ localStorage.setItem('km_pg_30d_param', q); }catch(e){}\n");
	b.append("            pgState.hist30=data.history;\n");
	b.append("            pgState.hist30Vol=sumVol(data.history);\n");
	b.append("            pgState.hist30State='ok';\n");
	b.append("            if(wrapEl.style.display==='block' && pgState.mode==='30d') renderChart();\n");
	b.append("            return;\n");
	b.append("          }\n");
	b.append("        } else {\n");
	b.append("          lastErr=(data && data.error)?data.error:('HTTP '+r.status);\n");
	b.append("        }\n");
	b.append("        tryNext(idx+1);\n");
	b.append("      });\n");
	b.append("    }).catch(function(err){\n");
	b.append("      lastErr=String(err&&err.message||err);\n");
	b.append("      tryNext(idx+1);\n");
	b.append("    });\n");
	b.append("  }\n");
	b.append("  tryNext(0);\n");
	b.append("}\n");

	b.append("\n");

	b.append("function renderChart(){\n");
	b.append("  syncModeButtons();\n");
	b.append("  if(pgState.mode==='30d'){\n");
	b.append("    if(pgState.hist30State==='loading'){\n");
	b.append("      readoutEl.textContent='Loading 30-day Pricegun history...';\n");
	b.append("      chartEl.innerHTML=''; footerEl.textContent='';\n");
	b.append("      return;\n");
	b.append("    }\n");
	b.append("    if(pgState.hist30State==='err'){\n");
	b.append("      readoutEl.textContent=pgState.hist30Reason||'No 30-day data available.';\n");
	b.append("      chartEl.innerHTML=''; footerEl.textContent='';\n");
	b.append("      return;\n");
	b.append("    }\n");
	b.append("  } else {\n");
	b.append("    if(!pgState.loaded){\n");
	b.append("      readoutEl.textContent='Loading Pricegun data...';\n");
	b.append("      chartEl.innerHTML=''; footerEl.textContent='';\n");
	b.append("      return;\n");
	b.append("    }\n");
	b.append("    if(!pgState.ok){\n");
	b.append("      readoutEl.textContent=pgState.reason||'No Pricegun data available.';\n");
	b.append("      chartEl.innerHTML=''; footerEl.textContent='';\n");
	b.append("      return;\n");
	b.append("    }\n");
	b.append("  }\n");
	b.append("  var pts=[];\n");
	b.append("  if(pgState.mode==='hist' || pgState.mode==='30d'){\n");
	b.append("    var srcHist=(pgState.mode==='30d')?(pgState.hist30||[]):pgState.hist;\n");
	b.append("    for(var i=0;i<srcHist.length;i++){\n");
	b.append("      var h=srcHist[i];\n");
	b.append("      var hp=parseDec(h.price);\n");
	b.append("      if(hp>0){\n");
	b.append("        pts.push({label:String(h.date||'').slice(0,10), shortLabel:String(h.date||'').slice(5,10), price:hp, vol:parseInt(h.volume,10)||0});\n");
	b.append("      }\n");
	b.append("    }\n");
	b.append("  } else {\n");
	b.append("    for(var j=pgState.sales.length-1;j>=0;j--){\n");
	b.append("      var s=pgState.sales[j];\n");
	b.append("      var sp=parseDec(s.unitPrice);\n");
	b.append("      if(sp>0){\n");
	b.append("        var dstr=String(s.date||'');\n");
	b.append("        pts.push({label:dstr.slice(0,10)+' '+dstr.slice(11,16)+' UTC', shortLabel:dstr.slice(5,10), price:sp, vol:parseInt(s.quantity,10)||1});\n");
	b.append("      }\n");
	b.append("    }\n");
	b.append("  }\n");
	b.append("  if(pts.length===0){\n");
	b.append("    readoutEl.textContent='No data points for this view.';\n");
	b.append("    chartEl.innerHTML=''; footerEl.textContent='';\n");
	b.append("    return;\n");
	b.append("  }\n");
	
	b.append("\n");
	b.append("  var minP=pts[0].price, maxP=pts[0].price, maxV=0;\n");
	b.append("  for(var k=0;k<pts.length;k++){\n");
	b.append("    if(pts[k].price<minP) minP=pts[k].price;\n");
	b.append("    if(pts[k].price>maxP) maxP=pts[k].price;\n");
	b.append("    if(pts[k].vol>maxV) maxV=pts[k].vol;\n");
	b.append("  }\n");
	b.append("  var padMin=minP, padMax=maxP;\n");
	b.append("  if(padMax===padMin){ var d=Math.max(1, padMax*0.05); padMin=Math.max(0,padMin-d); padMax=padMax+d; }\n");
	b.append("  else { var span=padMax-padMin; padMin=Math.max(0,padMin-span*0.08); padMax=padMax+span*0.08; }\n");
	b.append("\n");
	b.append("  var W=272, H=132, L=42, R=8, T=8, B=20;\n");
	b.append("  var pw=W-L-R, ph=H-T-B;\n");
	b.append("  function xAt(idx){ return pts.length===1 ? (L+pw/2) : (L+(idx/(pts.length-1))*pw); }\n");
	b.append("  function yAt(p){ return T + (1 - (p-padMin)/(padMax-padMin)) * ph; }\n");
	b.append("\n");
	b.append("  var svg=[];\n");
	b.append("  svg.push('<svg viewBox=\"0 0 '+W+' '+H+'\" width=\"100%\" style=\"display:block;font-family:Arial,Helvetica,sans-serif;\" xmlns=\"http://www.w3.org/2000/svg\">');\n");
	b.append("  // gridlines/y labels\n");
	b.append("  for(var g=0;g<=2;g++){\n");
	b.append("    var gy=T+(g/2)*ph;\n");
	b.append("    var gp=padMax-(g/2)*(padMax-padMin);\n");
	b.append("    svg.push('<line x1=\"'+L+'\" y1=\"'+gy.toFixed(1)+'\" x2=\"'+(W-R)+'\" y2=\"'+gy.toFixed(1)+'\" stroke=\"#e5e5e5\" stroke-width=\"1\"/>');\n");
	b.append("    svg.push('<text x=\"'+(L-4)+'\" y=\"'+(gy+3).toFixed(1)+'\" text-anchor=\"end\" font-size=\"8.5\" fill=\"#666666\">'+fmtShort(gp)+'</text>');\n");
	b.append("  }\n");
	b.append("  // volume\n");
	b.append("  if(maxV>0){\n");
	b.append("    var bw=Math.max(2, Math.min(10, pw/Math.max(pts.length,1)*0.55));\n");
	b.append("    for(var vi=0;vi<pts.length;vi++){\n");
	b.append("      var vh=(pts[vi].vol/maxV)*(ph*0.32);\n");
	b.append("      if(vh>0.5){\n");
	b.append("        var vx=xAt(vi)-bw/2;\n");
	b.append("        var vy=(T+ph)-vh;\n");
	b.append("        svg.push('<rect x=\"'+vx.toFixed(1)+'\" y=\"'+vy.toFixed(1)+'\" width=\"'+bw.toFixed(1)+'\" height=\"'+vh.toFixed(1)+'\" fill=\"#d6e2f5\"/>');\n");
	b.append("      }\n");
	b.append("    }\n");
	b.append("  }\n");
	b.append("  // price area/line\n");
	b.append("  var linePts=[], areaPts=[];\n");
	b.append("  for(var pi=0;pi<pts.length;pi++){\n");
	b.append("    var px=xAt(pi).toFixed(1), py=yAt(pts[pi].price).toFixed(1);\n");
	b.append("    linePts.push(px+','+py);\n");
	b.append("    areaPts.push(px+','+py);\n");
	b.append("  }\n");
	b.append("  if(pts.length>1){\n");
	b.append("    var baseY=(T+ph).toFixed(1);\n");
	b.append("    var poly=xAt(0).toFixed(1)+','+baseY+' '+areaPts.join(' ')+' '+xAt(pts.length-1).toFixed(1)+','+baseY;\n");
	b.append("    svg.push('<polygon points=\"'+poly+'\" fill=\"rgba(0,51,204,0.08)\"/>');\n");
	b.append("    svg.push('<polyline fill=\"none\" stroke=\"#0033cc\" stroke-width=\"1.6\" points=\"'+linePts.join(' ')+'\"/>');\n");
	b.append("  }\n");
	b.append("  var dotR=(pts.length>20)?'1.5':'2';\n");
	b.append("  for(var ci=0;ci<pts.length;ci++){\n");
	b.append("    svg.push('<circle cx=\"'+xAt(ci).toFixed(1)+'\" cy=\"'+yAt(pts[ci].price).toFixed(1)+'\" r=\"'+dotR+'\" fill=\"#0033cc\"/>');\n");
	b.append("  }\n");
	b.append("  // onHover\n");
	b.append("  svg.push('<line id=\"km-pg-vline\" x1=\"0\" y1=\"'+T+'\" x2=\"0\" y2=\"'+(T+ph)+'\" stroke=\"#999999\" stroke-dasharray=\"2,2\" stroke-width=\"1\" style=\"display:none;\"/>');\n");
	b.append("  svg.push('<circle id=\"km-pg-dot\" cx=\"0\" cy=\"0\" r=\"3.5\" fill=\"#cc0000\" stroke=\"#ffffff\" stroke-width=\"1\" style=\"display:none;\"/>');\n");
	b.append("  // X-axis labels\n");
	b.append("  svg.push('<text x=\"'+L+'\" y=\"'+(H-5)+'\" text-anchor=\"start\" font-size=\"8.5\" fill=\"#666666\">'+pts[0].shortLabel+'</text>');\n");
	b.append("  if(pts.length>2){\n");
	b.append("    var midIdx=Math.floor(pts.length/2);\n");
	b.append("    svg.push('<text x=\"'+xAt(midIdx).toFixed(1)+'\" y=\"'+(H-5)+'\" text-anchor=\"middle\" font-size=\"8.5\" fill=\"#666666\">'+pts[midIdx].shortLabel+'</text>');\n");
	b.append("  }\n");
	b.append("  if(pts.length>1){\n");
	b.append("    svg.push('<text x=\"'+(W-R)+'\" y=\"'+(H-5)+'\" text-anchor=\"end\" font-size=\"8.5\" fill=\"#666666\">'+pts[pts.length-1].shortLabel+'</text>');\n");
	b.append("  }\n");
	b.append("  // hit cols\n");
	b.append("  var stepW=pts.length>1?(pw/(pts.length-1)):pw;\n");
	b.append("  for(var hi=0;hi<pts.length;hi++){\n");
	b.append("    var hx=Math.max(L, xAt(hi)-stepW/2);\n");
	b.append("    var hw=Math.min(W-R-hx, (hi===0||hi===pts.length-1)?stepW/2:stepW);\n");
	b.append("    if(pts.length===1){ hx=L; hw=pw; }\n");
	b.append("    svg.push('<rect class=\"km-pg-hit\" data-i=\"'+hi+'\" x=\"'+hx.toFixed(1)+'\" y=\"'+T+'\" width=\"'+Math.max(4,hw).toFixed(1)+'\" height=\"'+ph+'\" fill=\"transparent\" style=\"cursor:crosshair;\"/>');\n");
	b.append("  }\n");
	b.append("  svg.push('</svg>');\n");
	b.append("  chartEl.innerHTML=svg.join('');\n");
	b.append("\n");
	b.append("  var vline=document.getElementById('km-pg-vline');\n");
	b.append("  var dot=document.getElementById('km-pg-dot');\n");
	b.append("  function showPoint(idx){\n");
	b.append("    var p=pts[idx]; if(!p) return;\n");
	b.append("    var volTxt=(pgState.mode==='sales')?('qty: '+fmtNum(p.vol)):('vol: '+fmtNum(p.vol));\n");
	b.append("    readoutEl.innerHTML='<b>'+p.label+'</b> - <b>'+fmtNum(p.price)+' Meat</b> ('+volTxt+')';\n");
	b.append("    if(vline && dot){\n");
	b.append("      var cx=xAt(idx).toFixed(1), cy=yAt(p.price).toFixed(1);\n");
	b.append("      vline.setAttribute('x1',cx); vline.setAttribute('x2',cx); vline.style.display='';\n");
	b.append("      dot.setAttribute('cx',cx); dot.setAttribute('cy',cy); dot.style.display='';\n");
	b.append("    }\n");
	b.append("  }\n");
	b.append("  showPoint(pts.length-1);\n");
	b.append("  var hits=chartEl.querySelectorAll('.km-pg-hit');\n");
	b.append("  for(var ri=0;ri<hits.length;ri++){\n");
	b.append("    hits[ri].addEventListener('mouseenter',function(){ showPoint(parseInt(this.getAttribute('data-i'),10)); });\n");
	b.append("  }\n");
	b.append("  var footVol=(pgState.mode==='30d')?pgState.hist30Vol:pgState.vol;\n");
	b.append("  var footNote=(pgState.mode==='30d' && pgState.hist30State==='fallback')?(' ('+pts.length+'d max)'):'';\n");
	b.append("  footerEl.textContent='Low: '+fmtShort(minP)+' | High: '+fmtShort(maxP)+' | Vol: '+fmtNum(footVol)+footNote;\n");
	b.append("}\n");
	b.append("\n");
	b.append("var preGraphH=null;\n");
	b.append("function setOpen(open, skipResize){\n");
	b.append("  if(open && typeof window.__kmCloseMall==='function'){ window.__kmCloseMall(); }\n");
	b.append("  wrapEl.style.display=open?'block':'none';\n");
	b.append("  toggleEl.textContent=open?'[hide graph]':'[show graph]';\n");
	b.append("  if(open){\n");
	b.append("    renderChart();\n");
	b.append("    try{\n");
	b.append("      if(!skipResize && window.opener && window.innerHeight && window.innerHeight<540){\n");
	b.append("        if(preGraphH===null) preGraphH=window.outerHeight;\n");
	b.append("        var chromeH=Math.max(0, window.outerHeight-window.innerHeight);\n");
	b.append("        window.resizeTo(window.outerWidth, 540+chromeH);\n");
	b.append("      }\n");
	b.append("    }catch(e){}\n");
	b.append("  } else {\n");
	b.append("    try{\n");
	b.append("      if(!skipResize && preGraphH!==null && window.opener){\n");
	b.append("        window.resizeTo(window.outerWidth, preGraphH);\n");
	b.append("        preGraphH=null;\n");
	b.append("      }\n");
	b.append("    }catch(e){}\n");
	b.append("  }\n");
	b.append("}\n");
	b.append("window.__kmCloseGraph=function(){ setOpen(false, true); };\n");
	b.append("toggleEl.addEventListener('click',function(ev){ ev.preventDefault(); setOpen(wrapEl.style.display==='none'||!wrapEl.style.display); });\n");
	b.append("btnClose.addEventListener('click',function(ev){ ev.preventDefault(); setOpen(false); });\n");
	b.append("btnHist.addEventListener('click',function(ev){ ev.preventDefault(); pgState.mode='hist'; renderChart(); });\n");
	b.append("if(btn30d){ btn30d.addEventListener('click',function(ev){ ev.preventDefault(); pgState.mode='30d'; if(pgState.hist30State==='idle' || pgState.hist30State==='err'){ load30d(); } renderChart(); }); }\n");
	b.append("btnSales.addEventListener('click',function(ev){ ev.preventDefault(); pgState.mode='sales'; renderChart(); });\n");
	b.append("\n");

	b.append("fetch(PG_HOST+'/api/'+ITEM_ID).then(function(r){\n");
	b.append("  return r.text().then(function(txt){\n");
	b.append("    var data=null; try{data=JSON.parse(txt);}catch(e){}\n");
	b.append("    pgState.loaded=true;\n");
	b.append("    if(!r.ok || !data){\n");
	b.append("      pgState.ok=false;\n");
	b.append("      pgState.reason=(data && data.error)?data.error:('HTTP '+r.status);\n");
	b.append("      if(valEl && valEl.textContent==='...') valEl.textContent='n/a';\n");
	b.append("      spdEl.textContent='n/a'; spdEl.title=pgState.reason;\n");
	b.append("      if(wrapEl.style.display==='block') renderChart();\n");
	b.append("      return;\n");
	b.append("    }\n");
	b.append("    var val=parseDec(data.value);\n");
	b.append("    var vol=parseInt(data.volume,10)||0;\n");
	b.append("    var hist=Array.isArray(data.history)?data.history:[];\n");
	b.append("    var sales=Array.isArray(data.sales)?data.sales:[];\n");
	b.append("    var hSum=0, hCnt=0;\n");
	b.append("    for(var i=0;i<hist.length;i++){ var hp=parseDec(hist[i].price); if(hp>0){ hSum+=hp; hCnt++; } }\n");
	b.append("    var histAvg=hCnt>0?(hSum/hCnt):0;\n");
	b.append("    if(val<=0 && histAvg>0) val=histAvg;\n");
	b.append("    pgState.ok=true; pgState.val=val; pgState.vol=vol; pgState.hist=hist; pgState.sales=sales;\n");
	b.append("\n");
	b.append("    var spd=0, spdDays=0, spdVol=0;\n");
	b.append("    if(hist.length>1){\n");
	b.append("      var todayUtc=new Date().toISOString().slice(0,10);\n");
	b.append("      var lastDay=String(hist[hist.length-1].date||'').slice(0,10);\n");
	b.append("      var endIdx=(lastDay===todayUtc)?(hist.length-1):hist.length;\n");
	b.append("      for(var j=0;j<endIdx;j++){ spdVol+=(parseInt(hist[j].volume,10)||0); }\n");
	b.append("      spdDays=endIdx; spd=spdDays>0?(spdVol/spdDays):0;\n");
	b.append("    } else if(hist.length===1){\n");
	b.append("      spdVol=parseInt(hist[0].volume,10)||0; spdDays=1; spd=spdVol;\n");
	b.append("    } else if(vol>0){\n");
	b.append("      spdVol=vol; spdDays=14; spd=vol/14;\n");
	b.append("    }\n");
	b.append("\n");
	b.append("    var lastSale=sales.length>0?parseDec(sales[0].unitPrice):0;\n");
	b.append("    var lastDate=(sales.length>0 && sales[0].date)?String(sales[0].date).slice(0,10):'';\n");
	b.append("    var tip='Pricegun value | Vol: '+fmtNum(vol);\n");
	b.append("    if(histAvg>0) tip+=' | 14d avg: '+fmtNum(histAvg)+' Meat';\n");
	b.append("    if(lastSale>0) tip+=' | Last sale: '+fmtNum(lastSale)+' Meat'+(lastDate?' ('+lastDate+')':'');\n");
	b.append("    if(val>0){ valEl.textContent=fmtNum(val)+' Meat'; valEl.title=tip; }\n");
	b.append("    else if(valEl.textContent==='...'){ valEl.textContent='n/a'; }\n");
	b.append("    var spdStr=spd>=100?fmtNum(spd):(spd>=10?spd.toFixed(1):(spd>0?spd.toFixed(2):'0'));\n");
	b.append("    spdEl.textContent=spdStr+'/day';\n");
	b.append("    spdEl.title=fmtNum(spdVol)+' sold over '+spdDays+' day(s) (total vol: '+fmtNum(vol)+')';\n");
	b.append("    if(wrapEl.style.display==='block') renderChart();\n");
	b.append("  });\n");
	b.append("}).catch(function(err){\n");
	b.append("  pgState.loaded=true; pgState.ok=false; pgState.reason=String(err&&err.message||err);\n");
	b.append("  if(valEl) valEl.textContent='n/a';\n");
	b.append("  spdEl.textContent='n/a';\n");
	b.append("  if(wrapEl.style.display==='block') renderChart();\n");
	b.append("});\n");
	b.append("})();</script>\n");
	return b.to_string();
}

// Mall listing imitation
// Interestingly, KoLmafia's block on mall.php requests (anti-mallbot) don't apply to relay scripts of any capacity
string build_mall_widget(item it, int item_id) {
	string js_name = json_escape(it.name);
	buffer b;
	b.append("\n<style>\n");
	b.append("#km-mall-wrap .itemtable { width:100%; padding:0; margin:0; border-collapse:collapse; font-size:10px; line-height:1.25; }\n");
	b.append("#km-mall-wrap .itemtable td { padding:2px 4px; vertical-align:middle; }\n");
	b.append("#km-mall-wrap .itemtable .price { white-space:nowrap; }\n");
	b.append("#km-mall-wrap .itemtable .store { text-align:left; }\n");
	b.append("#km-mall-wrap .itemtable .store a { display:inline-block; max-width:125px; overflow:hidden; text-overflow:ellipsis; white-space:nowrap; vertical-align:bottom; }\n");
	b.append("#km-mall-wrap tr.blackabove td { border-top:0; border-bottom:1px solid #999999; background:#f4f4f4; font-size:10px; padding:2px 4px; }\n");
	b.append("#km-mall-wrap tr.graybelow td { border-bottom:1px solid #dddddd; }\n");
	b.append("#km-mall-wrap tr.graybelow:last-child td { border-bottom:0; }\n");
	b.append("#km-mall-wrap .buyers { font-size:10px; white-space:nowrap; text-align:right; }\n");
	b.append("#km-mall-wrap .limited, #km-mall-wrap .limited a.nounder, #km-mall-wrap .limited a.buyone, #km-mall-wrap .limited a.buysome { color:gray; }\n");
	b.append("#km-mall-wrap td.small { text-align:right; white-space:nowrap; }\n");
	b.append("#km-mall-wrap td.stock { padding-right:5px; }\n");
	b.append("#km-mall-wrap a.nounder { text-decoration:none; }\n");
	b.append("#km-mall-wrap a.nounder:hover { text-decoration:underline; }\n");
	b.append("#km-mall-msg { display:none; padding:3px 5px; border-bottom:1px solid #cccccc; background:#ffffea; font-size:10px; text-align:center; }\n");
	b.append("#km-buysome-pop { display:none; position:fixed; z-index:9999; background:#ffffff; border:1px solid blue; padding:4px 6px; font-size:10px; box-shadow:0 2px 6px rgba(0,0,0,0.25); }\n");
	b.append("</style>\n");

	b.append("<div id=\"km-mall-wrap\" style=\"display:none;margin:6px auto;width:98%;\">\n");
	b.append("<table border=\"1\" cellpadding=\"0\" cellspacing=\"0\" width=\"100%\" bgcolor=\"#ffffff\" style=\"border-collapse:collapse;border-color:blue;\">\n");
	b.append("<tr><td bgcolor=\"blue\" style=\"color:#ffffff;padding:2px 6px;font-weight:bold;font-size:11px;\">");
	b.append("Mall Listings");
	b.append("<span style=\"float:right;font-weight:normal;font-size:10px;\">");
	b.append("<a href=\"#\" id=\"km-mall-refresh\" style=\"color:#ffffff;text-decoration:none;\">[refresh]</a> ");
	b.append("<a href=\"#\" id=\"km-mall-close\" style=\"color:#ffffff;text-decoration:none;\">[x]</a>");
	b.append("</span></td></tr>\n");
	b.append("<tr><td style=\"padding:0;\"><div id=\"km-mall-msg\"></div><div id=\"km-mall-body\" style=\"padding:0;overflow-x:auto;\"></div></td></tr>\n");
	b.append("</table></div>\n");
	b.append("<div id=\"km-buysome-pop\"><b>How Many?</b> <input type=\"text\" id=\"km-buysome-qty\" size=\"4\" class=\"text\" value=\"1\"> <input type=\"button\" id=\"km-buysome-go\" class=\"button\" value=\"Buy\"> <a href=\"#\" id=\"km-buysome-cancel\" style=\"font-size:10px;\">[x]</a></div>\n");

	b.append("<script>(function(){\n");
	b.append("var ITEM_ID=" + item_id + ";\n");
	b.append("var ITEM_NAME=\"" + js_name + "\";\n");
	b.append("var toggleEl=document.getElementById('km-mall-toggle');\n");
	b.append("var wrapEl=document.getElementById('km-mall-wrap');\n");
	b.append("var bodyEl=document.getElementById('km-mall-body');\n");
	b.append("var msgEl=document.getElementById('km-mall-msg');\n");
	b.append("var refreshEl=document.getElementById('km-mall-refresh');\n");
	b.append("var closeEl=document.getElementById('km-mall-close');\n");
	b.append("var popEl=document.getElementById('km-buysome-pop');\n");
	b.append("var popQty=document.getElementById('km-buysome-qty');\n");
	b.append("var popGo=document.getElementById('km-buysome-go');\n");
	b.append("var popCancel=document.getElementById('km-buysome-cancel');\n");
	b.append("if(!toggleEl || !wrapEl || !bodyEl) return;\n");
	b.append("\n");
	b.append("var mallLoaded=false, mallLoading=false, preMallSize=null, pendingBuySome=null;\n");
	b.append("function fmtNum(n){ return String(Math.round(Number(n)||0)).replace(/\\B(?=(\\d{3})+(?!\\d))/g,','); }\n");
	b.append("function parseNum(s){ return parseInt(String(s||'').replace(/[^\\d]/g,''),10)||0; }\n");
	b.append("function hidePop(){ if(popEl) popEl.style.display='none'; pendingBuySome=null; }\n");
	b.append("\n");
	b.append("function updateStockRow(pid, iid, qty){\n");
	b.append("  var row=document.getElementById('stock_'+pid+'_'+iid);\n");
	b.append("  if(!row) return;\n");
	b.append("  var stTd=row.querySelector('td.stock');\n");
	b.append("  if(!stTd) return;\n");
	b.append("  var cur=parseNum(stTd.textContent);\n");
	b.append("  if(qty>=cur){ row.parentNode.removeChild(row); }\n");
	b.append("  else { stTd.textContent=fmtNum(cur-qty); }\n");
	b.append("}\n");
	b.append("function bumpOwned(qty){\n");
	b.append("  if(!qty || qty<=0) return;\n");
	b.append("  var el=document.getElementById('km-owned-val');\n");
	b.append("  if(!el) return;\n");
	b.append("  el.textContent=fmtNum(parseNum(el.textContent)+qty);\n");
	b.append("}\n");
	b.append("function showMsg(html){\n");
	b.append("  msgEl.innerHTML=html+' <a href=\"#\" id=\"km-mall-msg-x\" style=\"font-size:10px;margin-left:6px;\">[x]</a>';\n");
	b.append("  msgEl.style.display='block';\n");
	b.append("  var x=document.getElementById('km-mall-msg-x');\n");
	b.append("  if(x){ x.addEventListener('click',function(ev){ ev.preventDefault(); msgEl.style.display='none'; }); }\n");
	b.append("}\n");
	b.append("\n");
	b.append("function fixLinks(root){\n");
	b.append("  var links=root.querySelectorAll('a[href]');\n");
	b.append("  for(var i=0;i<links.length;i++){\n");
	b.append("    var a=links[i];\n");
	b.append("    if(a.classList.contains('buyone') || a.classList.contains('buysome')) continue;\n");
	b.append("    if(a.closest && a.closest('#morestores')) continue;\n");
	b.append("    var href=a.getAttribute('href')||'';\n");
	b.append("    if(href && href!=='#'){ a.setAttribute('target','mainpane'); }\n");
	b.append("  }\n");
	b.append("}\n");
	b.append("\n");
	// Purchase
	b.append("function doBuy(url, fallbackRow, fallbackQty){\n");
	b.append("  showMsg('<span style=\"color:#666666;\">Buying...</span>');\n");
	b.append("  fetch(url,{credentials:'same-origin'}).then(function(r){ return r.text(); }).then(function(out){\n");
	b.append("    if(/^no\\|/i.test(out)){\n");
	b.append("      var parts=out.split('|');\n");
	b.append("      showMsg('<font color=\"red\"><b>Oops!</b> '+(parts[1]||out)+'</font>');\n");
	b.append("      return;\n");
	b.append("    }\n");
	b.append("    var stockMatched=false;\n");
	b.append("    var um=out.match(/update_stock\\(\\s*(\\d+)\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)\\s*\\)/i);\n");
	b.append("    if(um){\n");
	b.append("      stockMatched=true;\n");
	b.append("      var boughtQty=parseInt(um[3],10)||0;\n");
	b.append("      updateStockRow(um[1], um[2], boughtQty);\n");
	b.append("      bumpOwned(boughtQty);\n");
	b.append("    }\n");
	b.append("    var clean=out.replace(/<script[\\s\\S]*?<\\/script>/gi,'').trim();\n");
	b.append("    if(!stockMatched && fallbackRow && fallbackQty>0 && /You acquire|You spent/i.test(clean)){\n");
	b.append("      var rm=(fallbackRow.id||'').match(/^stock_(\\d+)_(\\d+)$/);\n");
	b.append("      if(rm){ updateStockRow(rm[1], rm[2], fallbackQty); }\n");
	b.append("      bumpOwned(fallbackQty);\n");
	b.append("    }\n");
	b.append("    showMsg(clean || 'Purchase complete.');\n");
	b.append("    try{\n");
	b.append("      if(window.opener && window.opener.top && window.opener.top.charpane && window.opener.top.charpane.location){\n");
	b.append("        window.opener.top.charpane.location.reload();\n");
	b.append("      }\n");
	b.append("    }catch(e){}\n");
	b.append("  }).catch(function(err){\n");
	b.append("    showMsg('<font color=\"red\">Error: '+(err&&err.message||err)+'</font>');\n");
	b.append("  });\n");
	b.append("}\n");
	b.append("\n");
	b.append("function compactMallTable(tbl){\n");
	b.append("  var itemHdr=tbl.querySelector('tr[id^=\"item_\"]');\n");
	b.append("  if(itemHdr && itemHdr.parentNode) itemHdr.parentNode.removeChild(itemHdr);\n");
	b.append("  var moreTr=tbl.querySelector('#morestores');\n");
	b.append("  if(moreTr && moreTr.parentNode) moreTr.parentNode.removeChild(moreTr);\n");
	b.append("  var colHdr=tbl.querySelector('tr.blackabove');\n");
	b.append("  if(colHdr && colHdr.cells && colHdr.cells.length>1){\n");
	b.append("    colHdr.deleteCell(0);\n");
	b.append("  }\n");
	b.append("  var rows=Array.prototype.slice.call(tbl.querySelectorAll('tr.graybelow'));\n");
	b.append("  var kept=0;\n");
	b.append("  for(var i=0;i<rows.length;i++){\n");
	b.append("    var r=rows[i];\n");
	b.append("    if(r.classList.contains('blackabove')) continue;\n");
	b.append("    if(kept>=6){\n");
	b.append("      if(r.parentNode) r.parentNode.removeChild(r);\n");
	b.append("      continue;\n");
	b.append("    }\n");
	b.append("    kept++;\n");
	b.append("    if(r.cells && r.cells.length>1 && !(r.cells[0].textContent||'').trim()){\n");
	b.append("      r.deleteCell(0);\n");
	b.append("    }\n");
	b.append("    var storeLink=r.querySelector('td.store a');\n");
	b.append("    if(storeLink){\n");
	b.append("      var sn=(storeLink.textContent||'').trim();\n");
	b.append("      storeLink.title=sn;\n");
	b.append("      var sTd=storeLink.parentNode;\n");
	b.append("      while(sTd.lastChild && sTd.lastChild.nodeType===3 && !sTd.lastChild.textContent.replace(/\\u00a0/g,'').trim()){\n");
	b.append("        sTd.removeChild(sTd.lastChild);\n");
	b.append("      }\n");
	b.append("    }\n");
	b.append("    var tds=r.querySelectorAll('td.small');\n");
	b.append("    for(var ti=0;ti<tds.length;ti++){\n");
	b.append("      if(!tds[ti].querySelector('a')){\n");
	b.append("        tds[ti].textContent=(tds[ti].textContent||'').replace(/\\u00a0/g,' ').replace(/\\s+/g,' ').trim();\n");
	b.append("      }\n");
	b.append("    }\n");
	b.append("  }\n");
	b.append("}\n");
	b.append("\n");
	b.append("function loadMallListings(force){\n");
	b.append("  if(mallLoading) return;\n");
	b.append("  if(mallLoaded && !force) return;\n");
	b.append("  mallLoading=true;\n");
	b.append("  hidePop();\n");
	b.append("  bodyEl.innerHTML='<center style=\"padding:8px;font-size:10px;color:#666666;\">Loading Mall listings...</center>';\n");
	b.append("  var p=new URLSearchParams({\n");
	b.append("    didadv:'0', pudnuggler:'\"'+ITEM_NAME+'\"', category:'allitems',\n");
	b.append("    consumable_byme:'0', weaponattribute:'3', wearable_byme:'0',\n");
	b.append("    nolimits:'0', max_price:'0', sortresultsby:'price',\n");
	b.append("    justitems:'0', x_cheapest:'6', km_raw:'1'\n");
	b.append("  });\n");
	b.append("  fetch('mall.php?'+p.toString(),{credentials:'same-origin'}).then(function(r){ return r.text(); }).then(function(html){\n");
	b.append("    mallLoading=false; mallLoaded=true;\n");
	b.append("    var doc=new DOMParser().parseFromString(html,'text/html');\n");
	b.append("    var tables=doc.querySelectorAll('table.itemtable');\n");
	b.append("    var target=null;\n");
	b.append("    for(var i=0;i<tables.length;i++){\n");
	b.append("      if(tables[i].querySelector('tr#item_'+ITEM_ID)){ target=tables[i]; break; }\n");
	b.append("    }\n");
	b.append("    if(!target && tables.length===1){ target=tables[0]; }\n");
	b.append("    if(!target){\n");
	b.append("      bodyEl.innerHTML='<center style=\"padding:8px;font-size:10px;\">No listings found in the Mall.</center>';\n");
	b.append("      return;\n");
	b.append("    }\n");
	b.append("    bodyEl.innerHTML='';\n");
	b.append("    var imported=document.importNode(target,true);\n");
	b.append("    compactMallTable(imported);\n");
	b.append("    fixLinks(imported);\n");
	b.append("    bodyEl.appendChild(imported);\n");
	b.append("  }).catch(function(err){\n");
	b.append("    mallLoading=false;\n");
	b.append("    bodyEl.innerHTML='<center style=\"padding:8px;font-size:10px;color:#c00;\">Error loading Mall listings: '+(err&&err.message||err)+'</center>';\n");
	b.append("  });\n");
	b.append("}\n");
	b.append("\n");
	b.append("bodyEl.addEventListener('click',function(ev){\n");
	b.append("  var a=ev.target.closest ? ev.target.closest('a') : null;\n");
	b.append("  if(!a) return;\n");
	b.append("  if(a.classList.contains('buyone')){\n");
	b.append("    ev.preventDefault();\n");
	b.append("    hidePop();\n");
	b.append("    doBuy(a.getAttribute('href'), a.closest('tr'), 1);\n");
	b.append("    return;\n");
	b.append("  }\n");
	b.append("  if(a.classList.contains('buysome')){\n");
	b.append("    ev.preventDefault();\n");
	b.append("    var rel=a.getAttribute('rel');\n");
	b.append("    if(!rel) return;\n");
	b.append("    pendingBuySome={url:rel, row:a.closest('tr')};\n");
	b.append("    var rect=a.getBoundingClientRect();\n");
	b.append("    popEl.style.display='block';\n");
	b.append("    var left=Math.max(8, Math.min(window.innerWidth-popEl.offsetWidth-8, rect.left-60));\n");
	b.append("    var top=Math.max(8, Math.min(window.innerHeight-popEl.offsetHeight-8, rect.bottom+4));\n");
	b.append("    popEl.style.left=left+'px';\n");
	b.append("    popEl.style.top=top+'px';\n");
	b.append("    popQty.value='1';\n");
	b.append("    popQty.focus();\n");
	b.append("    if(popQty.select) popQty.select();\n");
	b.append("    return;\n");
	b.append("  }\n");
	b.append("  var moreTr=a.closest ? a.closest('#morestores') : null;\n");
	b.append("  if(moreTr){\n");
	b.append("    ev.preventDefault();\n");
	b.append("    var murl=a.getAttribute('rel');\n");
	b.append("    if(!murl) return;\n");
	b.append("    var td=moreTr.querySelector('td');\n");
	b.append("    if(td) td.innerHTML='<font size=\"-1\"><b>Loading...</b></font>';\n");
	b.append("    var sep=murl.indexOf('?')===-1?'?':'&';\n");
	b.append("    fetch(murl+sep+'km_raw=1',{credentials:'same-origin'}).then(function(r){ return r.text(); }).then(function(rowsHtml){\n");
	b.append("      var tbl=bodyEl.querySelector('table.itemtable');\n");
	b.append("      if(moreTr.parentNode) moreTr.parentNode.removeChild(moreTr);\n");
	b.append("      if(!tbl) return;\n");
	b.append("      var tmp=document.createElement('table');\n");
	b.append("      tmp.innerHTML='<tbody>'+rowsHtml+'</tbody>';\n");
	b.append("      var tbody=tbl.tBodies[0]||tbl;\n");
	b.append("      while(tmp.tBodies[0] && tmp.tBodies[0].firstChild){\n");
	b.append("        var node=tmp.tBodies[0].firstChild;\n");
	b.append("        if(node.nodeType===1) fixLinks(node);\n");
	b.append("        tbody.appendChild(node);\n");
	b.append("      }\n");
	b.append("    }).catch(function(){ if(td) td.innerHTML='<font size=\"-1\" color=\"red\">Failed to load more stores.</font>'; });\n");
	b.append("  }\n");
	b.append("});\n");
	b.append("\n");
	b.append("function submitBuySome(){\n");
	b.append("  if(!pendingBuySome) return;\n");
	b.append("  var q=parseInt(popQty.value,10);\n");
	b.append("  if(!q || q<=0){ popQty.focus(); return; }\n");
	b.append("  var info=pendingBuySome;\n");
	b.append("  hidePop();\n");
	b.append("  doBuy(info.url+encodeURIComponent(String(q)), info.row, q);\n");
	b.append("}\n");
	b.append("popGo.addEventListener('click',submitBuySome);\n");
	b.append("popCancel.addEventListener('click',function(ev){ ev.preventDefault(); hidePop(); });\n");
	b.append("popQty.addEventListener('keydown',function(ev){\n");
	b.append("  if(ev.key==='Enter'){ ev.preventDefault(); submitBuySome(); }\n");
	b.append("  else if(ev.key==='Escape'){ ev.preventDefault(); hidePop(); }\n");
	b.append("});\n");
	b.append("\n");
	b.append("function setMallOpen(open, skipResize){\n");
	b.append("  if(open && typeof window.__kmCloseGraph==='function'){ window.__kmCloseGraph(); }\n");
	b.append("  if(!open) hidePop();\n");
	b.append("  wrapEl.style.display=open?'block':'none';\n");
	b.append("  toggleEl.textContent=open?'[hide listings]':'[mall listings]';\n");
	b.append("  if(open){\n");
	b.append("    loadMallListings(false);\n");
	b.append("    try{\n");
	b.append("      if(!skipResize && window.opener && window.innerWidth && window.innerHeight){\n");
	b.append("        if(preMallSize===null) preMallSize={w:window.outerWidth,h:window.outerHeight};\n");
	b.append("        var chromeW=Math.max(0, window.outerWidth-window.innerWidth);\n");
	b.append("        var chromeH=Math.max(0, window.outerHeight-window.innerHeight);\n");
	b.append("        var maxW=(window.screen&&window.screen.availWidth)?(window.screen.availWidth-40):1200;\n");
	b.append("        var maxH=(window.screen&&window.screen.availHeight)?(window.screen.availHeight-40):900;\n");
	b.append("        var tw=Math.min(maxW, Math.max(window.outerWidth, 470+chromeW));\n");
	b.append("        var th=Math.min(maxH, Math.max(window.outerHeight, 500+chromeH));\n");
	b.append("        window.resizeTo(tw, th);\n");
	b.append("      }\n");
	b.append("    }catch(e){}\n");
	b.append("  } else {\n");
	b.append("    try{\n");
	b.append("      if(!skipResize && preMallSize!==null && window.opener){\n");
	b.append("        window.resizeTo(preMallSize.w, preMallSize.h);\n");
	b.append("        preMallSize=null;\n");
	b.append("      }\n");
	b.append("    }catch(e){}\n");
	b.append("  }\n");
	b.append("}\n");
	b.append("window.__kmCloseMall=function(){ setMallOpen(false, true); };\n");
	b.append("toggleEl.addEventListener('click',function(ev){ ev.preventDefault(); setMallOpen(wrapEl.style.display==='none'||!wrapEl.style.display); });\n");
	b.append("closeEl.addEventListener('click',function(ev){ ev.preventDefault(); setMallOpen(false); });\n");
	b.append("refreshEl.addEventListener('click',function(ev){ ev.preventDefault(); loadMallListings(true); });\n");
	b.append("})();</script>\n");
	return b.to_string();
}

// resize popup 
string build_popup_resize_script(boolean tradeable) {
	int target_inner_h = tradeable ? 450 : 410;
	buffer b;
	b.append("\n<script>(function(){\n");
	b.append("try{\n");
	b.append("  if(!window.opener || !window.outerHeight || !window.innerHeight) return;\n");
	b.append("  var chromeH=Math.max(0, window.outerHeight-window.innerHeight);\n");
	b.append("  var maxH=(window.screen && window.screen.availHeight)?(window.screen.availHeight-40):900;\n");
	b.append("  var targetOuterH=Math.min(maxH, " + target_inner_h + "+chromeH);\n");
	b.append("  if(window.outerHeight<targetOuterH){\n");
	b.append("    window.resizeTo(window.outerWidth, targetOuterH);\n");
	b.append("  }\n");
	b.append("}catch(e){}\n");
	b.append("})();</script>\n");
	return b.to_string();
}

// Init
buffer changePage(buffer page) {
	matcher match = create_matcher("<!-- itemid: ([0-9]+?) -->", page);
	if (match.find()) {
		int item_id = to_int(match.group(1));
		item it = to_item(item_id);
		if (it != $item[none]) {
			boolean tradeable = is_tradeable(it);
			string header_snippet = create_header(it, item_id);
			string graph_widget = tradeable ? build_graph_widget(item_id) : "";
			string mall_widget = tradeable ? build_mall_widget(it, item_id) : "";
			string widgets = graph_widget + mall_widget;
			string resize_js = build_popup_resize_script(tradeable);
			int center_end = page.index_of("</center>");
			if (center_end != -1) {
				page.insert(center_end, header_snippet);
				if (widgets != "") {
					page.insert(center_end + length(header_snippet) + 9, widgets);
				}
			} else {
				int body_end = page.index_of("</body>");
				string combined = "<center>" + header_snippet + "</center>" + widgets;
				if (body_end != -1) {
					page.insert(body_end, combined);
				} else {
					page.append(combined);
				}
			}
			int body_end2 = page.index_of("</body>");
			if (body_end2 != -1) {
				page.insert(body_end2, resize_js);
			} else {
				page.append(resize_js);
			}
		}
	}

	write(page);
	return page;
}

void main() {
	visit_url().changePage();
}
