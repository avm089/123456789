package com.tactical.deltaassistant;

import android.app.Activity;
import android.os.Bundle;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.webkit.WebSettings;
import android.graphics.Color;

public class MainActivity extends Activity {
  @Override public void onCreate(Bundle state) {
    super.onCreate(state);
    WebView web = new WebView(this);
    web.setBackgroundColor(Color.rgb(13,18,17));
    WebSettings settings = web.getSettings();
    settings.setJavaScriptEnabled(true);
    settings.setDomStorageEnabled(true);
    web.setWebViewClient(new WebViewClient());
    setContentView(web);
    String html = "<!doctype html><html><meta name='viewport' content='width=device-width,initial-scale=1'><style>"
      + "body{background:#0d1211;color:#e9eee9;font:16px Arial;padding:20px}h1{color:#c4e878}"
      + ".card{background:#1b2420;border:1px solid #39483d;border-radius:14px;padding:16px;margin:14px 0}"
      + "input,button,select{padding:12px;margin:5px;border-radius:8px;border:1px solid #52624f;background:#263229;color:white;max-width:100%}"
      + "button{background:#9dbd57;color:#10150d;font-weight:bold}small{color:#a9b4aa}</style><body>"
      + "<h1>三角洲战术情报站</h1><small>离线基础版 · 数据由用户自行核验</small>"
      + "<div class='card'><h3>每日密码记录</h3><input id='map' placeholder='地图名称'><input id='code' placeholder='4位密码' maxlength='4' inputmode='numeric'><button onclick='addCode()'>保存密码</button><div id='codes'></div></div>"
      + "<div class='card'><h3>市场价格监控</h3><input id='item' placeholder='物品名称'><input id='price' placeholder='当前价格' type='number'><input id='target' placeholder='目标价格' type='number'><button onclick='addItem()'>添加监控</button><div id='items'></div></div>"
      + "<script>const get=k=>JSON.parse(localStorage.getItem(k)||'[]'),put=(k,v)=>localStorage.setItem(k,JSON.stringify(v));"
      + "function render(){document.getElementById('codes').innerHTML=get('codes').map(x=>'<p>'+x.map+'：'+x.code+'</p>').join('');document.getElementById('items').innerHTML=get('items').map(x=>'<p>'+x.name+' 当前 '+x.price+' / 目标 '+x.target+(x.price<=x.target?' ✓ 达标':'')+'</p>').join('')}"
      + "function addCode(){let a=get('codes');a.unshift({map:map.value,code:code.value});put('codes',a);render()}"
      + "function addItem(){let a=get('items');a.unshift({name:item.value,price:+price.value,target:+target.value});put('items',a);render()}render();</script></body></html>";
    web.loadDataWithBaseURL("https://localhost/", html, "text/html", "UTF-8", null);
  }
}
