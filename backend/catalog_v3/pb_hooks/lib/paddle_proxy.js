'use strict';
function failure(e,status,code){return e.json(status,{code:code});}
function decode(value){
  if(typeof value!=='string'||!value.length||value.length%4||
    !/^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$/.test(value))throw new Error('invalid_base64');
  const alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  const bytes=[];
  for(let i=0;i<value.length;i+=4){
    const a=alphabet.indexOf(value[i]),b=alphabet.indexOf(value[i+1]);
    const c=alphabet.indexOf(value[i+2]),d=alphabet.indexOf(value[i+3]);
    bytes.push((a<<2)|(b>>4));
    if(c>=0)bytes.push(((b&15)<<4)|(c>>2));
    if(d>=0)bytes.push(((c&3)<<6)|d);
  }
  return bytes;
}
function recognize(e){
  const started=Date.now(),metrics={transport:'unknown',clock:'wall_ms'};
  const suppliedId=e.request.header.get('X-OCR-Correlation-ID');
  metrics.correlation_id=/^[a-f0-9]{32}$/.test(suppliedId)?suppliedId:$security.randomString(32);
  function fail(status,code){metrics.status=status;return failure(e,status,code);}
  let token=null;
  const key='store.paddle.ocr.slot';
  try{
  const url=$os.getenv('STORE_OCR_URL');
  if($os.getenv('STORE_OCR_PROVIDER')!=='paddle-v5'||
    !['http://127.0.0.1:8765/ocr','http://100.97.247.4:8765/ocr'].includes(url))return fail(503,'paddle_not_configured');
  const actor=e.app.findRecordById('employees',e.auth.id);
  if(!['employee','manager','admin'].includes(actor.getString('role')))return fail(403,'ocr_forbidden');
  const contentType=e.request.header.get('Content-Type').toLowerCase();
  let input,file,header;
  let stamp=Date.now();
  if(/^multipart\/form-data(?:;|$)/.test(contentType)){
    metrics.transport='multipart';
    try{
      // 3 MiB file-memory threshold plus Go's 10 MiB value allowance
      // accommodates every legacy Base64 text form below the route body cap.
      e.request.parseMultipartForm(3145728);
      const form=e.request.multipartForm;
      if(form&&Object.keys(form.file).length===0){
        // Production B also accepted Base64 text multipart forms. Keep its
        // native binder and decoder; never allow hybrid file/Base64 requests.
        metrics.transport='legacy_base64';
        input=e.requestInfo().body;
      }else{
      // PocketBase Dart SDK adds @jsonPayload even for an empty body.
      const fields=form?Object.keys(form.value):[];
      const sdkEmpty=fields.length===1&&fields[0]==='@jsonPayload'&&
        form.value['@jsonPayload'].length===1&&form.value['@jsonPayload'][0]==='{}';
      if(!form||(fields.length&&!sdkEmpty)||Object.keys(form.file).length!==1||
        !form.file.image||form.file.image.length!==1)return fail(400,'invalid_ocr_request');
      header=form.file.image[0];
      if(header.size>9437184)return fail(413,'image_too_large');
      if(!header.size)return fail(400,'invalid_image');
      const media=header.header.get('Content-Type').toLowerCase();
      if(!((/\.jpe?g$/i.test(header.filename)&&media==='image/jpeg')||
        (/\.png$/i.test(header.filename)&&media==='image/png')))return fail(415,'unsupported_image');
      file=$filesystem.fileFromMultipart(header);
      metrics.input_bytes=file.size;
      }
    }catch(error){
      // PB 0.40.4's rereadable body limiter returns its native ApiError,
      // not Go's MaxBytesError. Preserve that 413 response/error contract.
      if((error.value&&error.value.status===413)||String(error).includes('Request entity too large'))throw error;
      if(String(error).includes('http: request body too large'))return fail(413,'image_too_large');
      return fail(400,'invalid_ocr_request');
    }
  }else{
    metrics.transport='legacy_base64';
    // Exactly the production B binder/error path, including malformed JSON
    // and supported form-urlencoded requests. Do not catch/rewrite its errors.
    input=e.requestInfo().body;
  }
  if(!file){
    if(Object.keys(input).some(k=>k!=='image_base64'))return fail(400,'invalid_ocr_request');
    if(typeof input.image_base64==='string'&&input.image_base64.length>12582912)return fail(413,'image_too_large');
  }
  metrics.request_parse_ms=Date.now()-stamp;
  token=$security.randomString(32);
  // Store.SetFunc holds the Go store mutex: atomic across isolated JSVMs.
  e.app.store().setFunc(key,old=>old||token);
  if(e.app.store().get(key)!==token)return fail(429,'ocr_busy');
    let bytes,png=false,jpeg=false;
    if(!file){
      stamp=Date.now();
      try{bytes=decode(input.image_base64);}catch(_){return fail(400,'invalid_image');}
      metrics.base64_decode_ms=Date.now()-stamp;
      metrics.input_bytes=bytes.length;
      if(bytes.length>9437184)return fail(413,'image_too_large');
    }
    stamp=Date.now();
    if(file){
      const reader=file.reader.open();
      try{bytes=toBytes(reader,8);}finally{reader.close();}
    }
    png=[137,80,78,71,13,10,26,10].every((b,i)=>bytes[i]===b);
    jpeg=bytes[0]===255&&bytes[1]===216&&bytes[2]===255;
    if((!png&&!jpeg)||(file&&header.header.get('Content-Type').toLowerCase()!==(png?'image/png':'image/jpeg')))return fail(415,'unsupported_image');
    // Signature is only a precheck. Existing upstream OpenCV validation must
    // fully decode the image before OCR; JSVM exposes no image decoder.
    metrics.signature_validation_ms=Date.now()-stamp;
    stamp=Date.now();
    const form=new FormData();
    form.append('image',file||$filesystem.fileFromBytes(bytes,png?'document.png':'document.jpg'));
    metrics.upstream_form_setup_ms=Date.now()-stamp;
    let response;
    stamp=Date.now();
    try{response=$http.send({url:url,method:'POST',body:form,timeout:195,headers:{'X-OCR-Correlation-ID':metrics.correlation_id}});}
    catch(_){return fail(503,'ocr_unavailable_or_proxy_timeout');}
    finally{metrics.upstream_http_including_multipart_ms=Date.now()-stamp;}
    if(response.statusCode!==200){
      const status=[400,413,429,504].includes(response.statusCode)?response.statusCode:503;
      return fail(status,'ocr_upstream_'+status);
    }
    const result=response.json;
    if(response.body.length>1048576||!result||result.status!=='ok'||result.engine!=='PaddleOCR PP-OCRv5'||!Array.isArray(result.products)||result.products.length>500)return fail(502,'invalid_paddle_response');
    metrics.status=200;
    if(typeof result.processing_seconds==='number')metrics.ocr_processing_seconds=result.processing_seconds;
    return e.json(200,result);
  }finally{
    if(token)e.app.store().setFunc(key,old=>old===token?null:old);
    metrics.handler_ms=Date.now()-started;
    console.log('storeflow.ocr '+JSON.stringify(metrics));
  }
}
module.exports={recognize,decode};
