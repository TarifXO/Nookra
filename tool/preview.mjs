import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
const root=path.resolve(process.argv[2]||'build');
const port=Number(process.argv[3]||4610);
const mime={'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.png':'image/png','.ttf':'font/ttf','.otf':'font/otf','.css':'text/css','.svg':'image/svg+xml'};
http.createServer((req,res)=>{try{
 const url=new URL(req.url,'http://localhost');
 if(url.pathname==='/studio'){res.writeHead(302,{Location:'/studio/'});res.end();return;}
 const admin=url.pathname.startsWith('/studio/');
 const base=path.join(root,admin?'admin':'web');
 const pathname=decodeURIComponent(admin?url.pathname.slice(7):url.pathname);
 let file=path.resolve(base,'.'+(pathname==='/'?'/index.html':pathname));
 if(!file.startsWith(base+path.sep)){res.writeHead(403);res.end();return;}
 if(!fs.existsSync(file)||fs.statSync(file).isDirectory()){file=path.join(base,'index.html');}
 res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');
 res.setHeader('Cache-Control','no-store');
 fs.createReadStream(file).pipe(res);
 }catch(_){res.writeHead(400);res.end('Invalid request');}
}).listen(port,'127.0.0.1',()=>console.log('Storefront: http://127.0.0.1:'+port+' | Admin: http://127.0.0.1:'+port+'/studio/'));