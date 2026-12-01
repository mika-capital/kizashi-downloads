using System;
using Microsoft.Web.WebView2.WinForms;
using System.Diagnostics;
using System.Windows.Forms;
ApplicationConfiguration.Initialize();
var form = new Form { Text="キザシ｜支店", Width=1280, Height=850, StartPosition=FormStartPosition.CenterScreen };
var web = new WebView2 { Dock=DockStyle.Fill }; form.Controls.Add(web);
form.Shown += async (_,_) => { await web.EnsureCoreWebView2Async(); web.CoreWebView2.NavigationStarting += (_,e) => { if(Uri.TryCreate(e.Uri,UriKind.Absolute,out var u) && u.Host != "kizashi-mika.mklmnv.chatgpt.site") { e.Cancel=true; if(u.Scheme=="https"||u.Scheme=="http") Process.Start(new ProcessStartInfo(e.Uri){UseShellExecute=true}); } }; web.Source=new Uri("https://kizashi-mika.mklmnv.chatgpt.site/app?demo=1&view=today"); };
Application.Run(form);
