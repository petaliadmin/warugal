// Régénère lib/domain/phone/countries.dart.
// npm i libphonenumber-js && node generate.js ../../lib/domain/phone/countries.dart
const m=require('libphonenumber-js/metadata.mobile.json'),ex=require('libphonenumber-js/examples.mobile.json');
const {getCountries,getCountryCallingCode,getExampleNumber}=require('libphonenumber-js/mobile');const {Metadata}=require('libphonenumber-js/core');
const fr=new Intl.DisplayNames(['fr'],{type:'region'}),en=new Intl.DisplayNames(['en'],{type:'region'});
const out=[];
for(const c of getCountries()){
  const e=getExampleNumber(c,ex); if(!e||['AC','TA'].includes(c)) continue;
  const md=new Metadata(m);md.selectNumberingPlan(c);
  const pat=md.numberingPlan.nationalNumberPattern();
  const t=md.numberingPlan.type('MOBILE');const mp=t?t.pattern():pat;
  const lens=(t&&t.possibleLengths())||md.possibleLengths();
  const intl=e.formatInternational().replace('+'+e.countryCallingCode,'').trim().replace(/-/g,' ').replace(/[^\d ]/g,'');
  const tr=md.numberingPlan.nationalPrefix()||'';
  // Orange est l'exemple le plus parlant au Sénégal.
  out.push([c,getCountryCallingCode(c),fr.of(c),en.of(c),mp,tr,lens,c==='SN'?'77 123 45 67':intl]);
}
const q=s=>"r'"+s.replace(/\s/g,'')+"'",n=s=>"'"+s.replace(/'/g,'’')+"'";
let d=`// Généré par tool/countries/generate.js à partir de libphonenumber. Ne pas
// modifier à la main.
import 'country.dart';

/// Pays et format de leurs numéros mobiles, dans l'ordre des codes ISO.
const allCountries = [
`;
for(const [c,cc,f,e,p,t,l,i] of out) d+=`  Country('${c}', '${cc}', ${n(f)}, ${n(e)}, ${q(p)}, '${t}', ${Math.max(...l)}, '${i}'),\n`;
d+='];\n';require('fs').writeFileSync(process.argv[2],d);
