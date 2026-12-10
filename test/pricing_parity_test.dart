import 'dart:convert';

import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/money.dart';
import 'package:flutter_test/flutter_test.dart';

// Expected figures come from the web's src/utils/pricingCalculations.js
// (calculateTotal and calculateJobVATBreakdown).
const _webCases = [
  r'{"id":"single vat=false incl=false exempt=false null","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":false,"incl":false,"exempt":false,"type":null,"value":null,"total":280,"vat":0}',
  r'{"id":"single vat=false incl=false exempt=false percent,20","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":false,"incl":false,"exempt":false,"type":"percent","value":20,"total":224,"vat":0}',
  r'{"id":"single vat=false incl=false exempt=false percent,100","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":false,"incl":false,"exempt":false,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"single vat=false incl=false exempt=false percent,150","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":false,"incl":false,"exempt":false,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"single vat=false incl=false exempt=false fixed,80","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":false,"incl":false,"exempt":false,"type":"fixed","value":80,"total":200,"vat":0}',
  r'{"id":"single vat=false incl=false exempt=false fixed,0","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":false,"incl":false,"exempt":false,"type":"fixed","value":0,"total":280,"vat":0}',
  r'{"id":"single vat=false incl=false exempt=false fixed,9999","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":false,"incl":false,"exempt":false,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=false null","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":false,"type":null,"value":null,"total":280,"vat":46.66666666666666}',
  r'{"id":"single vat=true incl=true exempt=false percent,20","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":false,"type":"percent","value":20,"total":224,"vat":37.333333333333314}',
  r'{"id":"single vat=true incl=true exempt=false percent,100","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":false,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=false percent,150","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":false,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=false fixed,80","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":false,"type":"fixed","value":80,"total":200,"vat":33.333333333333314}',
  r'{"id":"single vat=true incl=true exempt=false fixed,0","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":false,"type":"fixed","value":0,"total":280,"vat":46.66666666666666}',
  r'{"id":"single vat=true incl=true exempt=false fixed,9999","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":false,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=false null","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":false,"type":null,"value":null,"total":336,"vat":56}',
  r'{"id":"single vat=true incl=false exempt=false percent,20","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":false,"type":"percent","value":20,"total":268.8,"vat":44.800000000000004}',
  r'{"id":"single vat=true incl=false exempt=false percent,100","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":false,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=false percent,150","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":false,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=false fixed,80","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":false,"type":"fixed","value":80,"total":240,"vat":40}',
  r'{"id":"single vat=true incl=false exempt=false fixed,0","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":false,"type":"fixed","value":0,"total":336,"vat":56}',
  r'{"id":"single vat=true incl=false exempt=false fixed,9999","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":false,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=true null","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":true,"type":null,"value":null,"total":280,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=true percent,20","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":true,"type":"percent","value":20,"total":224,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=true percent,100","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":true,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=true percent,150","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":true,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=true fixed,80","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":true,"type":"fixed","value":80,"total":200,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=true fixed,0","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":true,"type":"fixed","value":0,"total":280,"vat":0}',
  r'{"id":"single vat=true incl=true exempt=true fixed,9999","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":true,"exempt":true,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=true null","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":true,"type":null,"value":null,"total":280,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=true percent,20","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":true,"type":"percent","value":20,"total":224,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=true percent,100","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":true,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=true percent,150","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":true,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=true fixed,80","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":true,"type":"fixed","value":80,"total":200,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=true fixed,0","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":true,"type":"fixed","value":0,"total":280,"vat":0}',
  r'{"id":"single vat=true incl=false exempt=true fixed,9999","tasks":[{"name":"x","quantity":1,"price":280}],"enabled":true,"incl":false,"exempt":true,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"qty vat=false incl=false exempt=false null","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":false,"incl":false,"exempt":false,"type":null,"value":null,"total":150.97,"vat":0}',
  r'{"id":"qty vat=false incl=false exempt=false percent,20","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":false,"incl":false,"exempt":false,"type":"percent","value":20,"total":120.776,"vat":0}',
  r'{"id":"qty vat=false incl=false exempt=false percent,100","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":false,"incl":false,"exempt":false,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"qty vat=false incl=false exempt=false percent,150","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":false,"incl":false,"exempt":false,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"qty vat=false incl=false exempt=false fixed,80","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":false,"incl":false,"exempt":false,"type":"fixed","value":80,"total":70.97,"vat":0}',
  r'{"id":"qty vat=false incl=false exempt=false fixed,0","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":false,"incl":false,"exempt":false,"type":"fixed","value":0,"total":150.97,"vat":0}',
  r'{"id":"qty vat=false incl=false exempt=false fixed,9999","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":false,"incl":false,"exempt":false,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=false null","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":false,"type":null,"value":null,"total":150.97,"vat":25.161666666666655}',
  r'{"id":"qty vat=true incl=true exempt=false percent,20","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":false,"type":"percent","value":20,"total":120.776,"vat":20.129333333333328}',
  r'{"id":"qty vat=true incl=true exempt=false percent,100","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":false,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=false percent,150","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":false,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=false fixed,80","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":false,"type":"fixed","value":80,"total":70.97,"vat":11.82833333333333}',
  r'{"id":"qty vat=true incl=true exempt=false fixed,0","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":false,"type":"fixed","value":0,"total":150.97,"vat":25.161666666666655}',
  r'{"id":"qty vat=true incl=true exempt=false fixed,9999","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":false,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=false null","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":false,"type":null,"value":null,"total":181.164,"vat":30.194}',
  r'{"id":"qty vat=true incl=false exempt=false percent,20","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":false,"type":"percent","value":20,"total":144.9312,"vat":24.1552}',
  r'{"id":"qty vat=true incl=false exempt=false percent,100","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":false,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=false percent,150","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":false,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=false fixed,80","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":false,"type":"fixed","value":80,"total":85.164,"vat":14.194}',
  r'{"id":"qty vat=true incl=false exempt=false fixed,0","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":false,"type":"fixed","value":0,"total":181.164,"vat":30.194}',
  r'{"id":"qty vat=true incl=false exempt=false fixed,9999","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":false,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=true null","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":true,"type":null,"value":null,"total":150.97,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=true percent,20","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":true,"type":"percent","value":20,"total":120.776,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=true percent,100","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":true,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=true percent,150","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":true,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=true fixed,80","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":true,"type":"fixed","value":80,"total":70.97,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=true fixed,0","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":true,"type":"fixed","value":0,"total":150.97,"vat":0}',
  r'{"id":"qty vat=true incl=true exempt=true fixed,9999","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":true,"exempt":true,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=true null","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":true,"type":null,"value":null,"total":150.97,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=true percent,20","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":true,"type":"percent","value":20,"total":120.776,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=true percent,100","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":true,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=true percent,150","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":true,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=true fixed,80","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":true,"type":"fixed","value":80,"total":70.97,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=true fixed,0","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":true,"type":"fixed","value":0,"total":150.97,"vat":0}',
  r'{"id":"qty vat=true incl=false exempt=true fixed,9999","tasks":[{"name":"x","quantity":2,"price":45.5},{"name":"x","quantity":3,"price":19.99}],"enabled":true,"incl":false,"exempt":true,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"mixed vat=false incl=false exempt=false null","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":false,"incl":false,"exempt":false,"type":null,"value":null,"total":230,"vat":0}',
  r'{"id":"mixed vat=false incl=false exempt=false percent,20","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":false,"incl":false,"exempt":false,"type":"percent","value":20,"total":184,"vat":0}',
  r'{"id":"mixed vat=false incl=false exempt=false percent,100","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":false,"incl":false,"exempt":false,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"mixed vat=false incl=false exempt=false percent,150","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":false,"incl":false,"exempt":false,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"mixed vat=false incl=false exempt=false fixed,80","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":false,"incl":false,"exempt":false,"type":"fixed","value":80,"total":150,"vat":0}',
  r'{"id":"mixed vat=false incl=false exempt=false fixed,0","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":false,"incl":false,"exempt":false,"type":"fixed","value":0,"total":230,"vat":0}',
  r'{"id":"mixed vat=false incl=false exempt=false fixed,9999","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":false,"incl":false,"exempt":false,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=false null","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":false,"type":null,"value":null,"total":230,"vat":21.428571428571416}',
  r'{"id":"mixed vat=true incl=true exempt=false percent,20","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":false,"type":"percent","value":20,"total":184,"vat":17.14285714285714}',
  r'{"id":"mixed vat=true incl=true exempt=false percent,100","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":false,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=false percent,150","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":false,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=false fixed,80","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":false,"type":"fixed","value":80,"total":150,"vat":13.975155279503106}',
  r'{"id":"mixed vat=true incl=true exempt=false fixed,0","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":false,"type":"fixed","value":0,"total":230,"vat":21.428571428571416}',
  r'{"id":"mixed vat=true incl=true exempt=false fixed,9999","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":false,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=false null","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":false,"type":null,"value":null,"total":255,"vat":25}',
  r'{"id":"mixed vat=true incl=false exempt=false percent,20","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":false,"type":"percent","value":20,"total":204,"vat":20}',
  r'{"id":"mixed vat=true incl=false exempt=false percent,100","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":false,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=false percent,150","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":false,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=false fixed,80","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":false,"type":"fixed","value":80,"total":166.30434782608697,"vat":16.304347826086957}',
  r'{"id":"mixed vat=true incl=false exempt=false fixed,0","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":false,"type":"fixed","value":0,"total":255,"vat":25}',
  r'{"id":"mixed vat=true incl=false exempt=false fixed,9999","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":false,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=true null","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":true,"type":null,"value":null,"total":230,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=true percent,20","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":true,"type":"percent","value":20,"total":184,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=true percent,100","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":true,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=true percent,150","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":true,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=true fixed,80","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":true,"type":"fixed","value":80,"total":150,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=true fixed,0","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":true,"type":"fixed","value":0,"total":230,"vat":0}',
  r'{"id":"mixed vat=true incl=true exempt=true fixed,9999","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":true,"exempt":true,"type":"fixed","value":9999,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=true null","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":true,"type":null,"value":null,"total":230,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=true percent,20","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":true,"type":"percent","value":20,"total":184,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=true percent,100","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":true,"type":"percent","value":100,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=true percent,150","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":true,"type":"percent","value":150,"total":0,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=true fixed,80","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":true,"type":"fixed","value":80,"total":150,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=true fixed,0","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":true,"type":"fixed","value":0,"total":230,"vat":0}',
  r'{"id":"mixed vat=true incl=false exempt=true fixed,9999","tasks":[{"name":"x","quantity":1,"price":100,"vatRate":20},{"name":"x","quantity":2,"price":50,"vatRate":5},{"name":"x","quantity":1,"price":30,"vatRate":0}],"enabled":true,"incl":false,"exempt":true,"type":"fixed","value":9999,"total":0,"vat":0}',
];

Map<String, dynamic> _job(Map<String, dynamic> c) => {
  'vatEnabled': c['enabled'],
  'pricesIncludeVAT': c['incl'],
  'customerVatExempt': c['exempt'],
  'vatRate': 20,
  'discountType': c['type'],
  'discountValue': c['value'],
};

void main() {
  final cases = _webCases
      .map((row) => jsonDecode(row) as Map<String, dynamic>)
      .toList();

  test('job total matches the web for every discount and VAT setting', () {
    for (final c in cases) {
      final job = HomeJobModel.fromMap(_job(c));
      expect(
        job.calculateQuoteTotal(c['tasks'] as List),
        closeTo(c['total'] as num, 0.001),
        reason: c['id'] as String,
      );
    }
  });

  test('Invoice Hub total and VAT match the web', () {
    for (final c in cases) {
      final totals = totalsForJob(
        job: _job(c),
        tasks: (c['tasks'] as List).cast<Map<String, dynamic>>(),
      );
      expect(
        totals.total,
        closeTo(c['total'] as num, 0.001),
        reason: c['id'] as String,
      );
      expect(
        totals.vat,
        closeTo(c['vat'] as num, 0.001),
        reason: c['id'] as String,
      );
    }
  });

  test('fixed discount on VAT-inclusive prices', () {
    final totals = jobTotals(
      [(amount: 280, vatRate: 20)],
      pricesIncludeVAT: true,
      discountType: 'fixed',
      discountValue: 80,
    );
    expect(totals.subtotal, closeTo(233.33, 0.005));
    expect(totals.discount, closeTo(66.67, 0.005));
    expect(totals.vat, closeTo(33.33, 0.005));
    expect(totals.total, closeTo(200, 0.001));
  });

  test('a job without line items keeps its stored total', () {
    final job = {
      'vatEnabled': true,
      'pricesIncludeVAT': false,
      'vatRate': 20,
      'totalAmount': 216,
      'discountType': 'percent',
      'discountValue': 10,
    };
    expect(HomeJobModel.fromMap(job).calculateQuoteTotal([]), 216);
    final totals = totalsForJob(job: job, tasks: []);
    expect(totals.total, closeTo(216, 0.001));
    expect(totals.discount, 0);
  });

  test('a percent discount is saved in the form the web reads', () {
    final job = HomeJobModel.fromMap({
      'discountType': 'percent',
      'discountValue': 10,
    });
    expect(job.toMap()['discountType'], 'percent');
    expect(
      HomeJobModel.fromMap({
        'discountType': 'percentage',
      }).toMap()['discountType'],
      'percent',
    );
    expect(
      HomeJobModel.fromMap({'discountType': 'fixed'}).toMap()['discountType'],
      'fixed',
    );
  });
}
