export function GET(){return Response.json({ok:true,version:'0.1.0',sandbox:process.env.VFC_TEST_DATA==='true'},{headers:{'Cache-Control':'no-store'}});}
