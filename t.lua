local Y={}

Y.avx512_auto=os.getenv('YB_AVX512')=='1'
local E_DENETLE=os.getenv('YB_DENETLE')~=nil
local E_IZ=os.getenv('YB_IZ')

Y.saf={sabit=1,metin=1,genel_adres=1,yuva_adres=1,param=1,
  topla=1,cikar=1,carp=1,ve=1,veya=1,xor=1,sola=1,saga=1,
  carp_yuksek=1,carp_yuksek_s=1,tersle=1,bitnot=1,kiyas=1,sec=1,genislet=1,
  bit_say=1,ilk_bit=1,son_bit=1,bayt_ters=1,bit_ters=1,
  ftopla=1,fcikar=1,fcarp=1,fbol=1,fkiyas=1,fkarekok=1,
  f2f=1,i2f=1,fbit=1,fters=1}

Y.terminal={dal=1,kosul=1,don=1,tuzak=1}

function Y.islev(ad)
  return {ad=ad,d={},n=0,bloklar={},blok_no=0,yuva=0,yuvalar={},sabitler={}}
end

function Y.blok(f)
  f.blok_no=f.blok_no+1
  local b={no=f.blok_no,k={},oncul={},ardil={},muhurlu=false,bitti=false,
           tanim={},eksik={},eksik_sira={}}
  f.bloklar[#f.bloklar+1]=b
  return b
end

function Y.ek(f,b,t)
  f.n=f.n+1; t.id=f.n; t.blok=b; t.tur=t.tur or 'i'
  f.d[f.n]=t
  if b and not b.bitti then b.k[#b.k+1]=f.n end
  return f.n
end

function Y.ek_bas(f,b,t)
  f.n=f.n+1; t.id=f.n; t.blok=b; t.tur=t.tur or 'i'
  f.d[f.n]=t
  local i=1
  while b.k[i] and f.d[b.k[i]].op=='phi' do i=i+1 end
  table.insert(b.k,i,f.n)
  return f.n
end

function Y.sabit(f,v)
  local anahtar=tostring(v)
  local s=f.sabitler[anahtar]
  if s then return s end

  local g=f.bloklar[1]
  f.n=f.n+1
  local t={op='sabit',s=v,id=f.n,blok=g,tur='i'}
  f.d[f.n]=t
  table.insert(g.k,1,f.n)
  f.sabitler[anahtar]=f.n
  return f.n
end

function Y.bagla(o,a)
  o.ardil[#o.ardil+1]=a; a.oncul[#a.oncul+1]=o
end

function Y.bitir(f,b,t)
  if b.bitti then return end
  local id=Y.ek(f,b,t); b.bitti=true; b.son=id; return id
end

function Y.yaz(f,b,v,deger) b.tanim[v]=deger end

function Y.oku(f,b,v)
  local d=b.tanim[v]
  if d then return d end
  return Y.oku_ardisik(f,b,v)
end

function Y.oku_ardisik(f,b,v)
  local deger
  if not b.muhurlu then
    deger=Y.ek_bas(f,b,{op='phi',girdi={},degisken=v})
    b.eksik[v]=deger; b.eksik_sira[#b.eksik_sira+1]=v
  elseif #b.oncul==1 then
    deger=Y.oku(f,b.oncul[1],v)
    b.tanim[v]=deger
    return deger
  else
    deger=Y.ek_bas(f,b,{op='phi',girdi={},degisken=v})
    b.tanim[v]=deger
    deger=Y.phi_doldur(f,b,deger,v)
  end
  b.tanim[v]=deger
  return deger
end

function Y.phi_doldur(f,b,phi,v)
  local t=f.d[phi]
  for _,o in ipairs(b.oncul) do
    t.girdi[#t.girdi+1]={o,Y.oku(f,o,v)}
  end
  return Y.phi_sadelestir(f,phi)
end

function Y.phi_sadelestir(f,phi)
  local t=f.d[phi]; local ayni=nil
  for _,g in ipairs(t.girdi) do
    local o=g[2]
    if o~=phi and o~=ayni then
      if ayni~=nil then return phi end
      ayni=o
    end
  end
  if ayni==nil then return phi end
  t.op='kopya'; t.a=ayni; t.girdi=nil
  return phi
end

function Y.muhurle(f,b)
  if b.muhurlu then return end
  b.muhurlu=true

  local sira=b.eksik_sira
  b.eksik_sira={}
  for _,v in ipairs(sira) do
    local phi=b.eksik[v]
    if phi then Y.phi_doldur(f,b,phi,v) end
  end
  b.eksik={}
end

function Y.phi_temizle(f)
  local herhangi=false
  local degisti=true
  local tur=0
  while degisti and tur<50 do
    degisti=false; tur=tur+1
    for _,b in ipairs(f.bloklar) do
      for _,id in ipairs(b.k) do
        local t=f.d[id]
        if t.op=='phi' and t.girdi then
          local ayni,onemsiz=nil,true
          for _,g in ipairs(t.girdi) do
            local o=Y.coz(f,g[2])
            if o~=id and o~=ayni then
              if ayni~=nil then onemsiz=false; break end
              ayni=o
            end
          end
          if onemsiz and ayni then
            t.op='kopya'; t.a=ayni; t.girdi=nil; degisti=true; herhangi=true
          end
        end
      end
    end
  end
  return herhangi
end

function Y.coz(f,id)
  local g=0
  while id and f.d[id] and f.d[id].op=='kopya' do
    id=f.d[id].a; g=g+1
    if g>10000 then break end
  end
  return id
end

Y.blob={['seyrek_karma_indis_u8_i8_i32']=1,['seyrek_çift_indis_u8_i16_i32']=1,['yoğun_çift_u8_i16_i32']=1,['satır_topla_çıkar_i16']=1,['satır_topla_çıkar_i8_i16']=1,['satır_topla_çıkar_karma']=1,['satır_çarp_kırp_indis4_i8_i16_u8']=1,['indis4_u8']=1,['seyrek_blok_indis_u8_i8_i32']=1,['seyrek_blok_u8_i8_i32']=1,['kırp_i32_u8']=1,['kare_kırp_i16_u8']=1,['nokta_u8_i8']=1,
  ['vektör_topla_i8_i16']=1,['vektör_çıkar_i8_i16']=1,
  ['katla_u8_i8_i32']=1,['işlemci_özellikleri']=1,['kırp_i16_u8']=1,
  ['vektör_topla_i16']=1,['vektör_çıkar_i16']=1,['vektör_topla_i32']=1,
  ['vektör_topla_çıkar_i16']=1,['vektör_topla_çıkar_i32']=1,
  ['vektör_enbüyük_i16']=1,['vektör_topla_i16_i32']=1,['yoğun_i16']=1,['havuz_i16']=1,['taş_havuz_i16']=1,['taşlar_havuz_i16']=1,
  ['yoğun_blok_u8_i8_i32']=1,['karışım_i32']=1,['nokta8_i16']=1,
  ['nokta_u8_i8_i32']=1,['böl_ekle_i32_u8']=1,['karışım4_i32']=1,
  ['kaydır_kırp_i16_u8']=1,['ekle_relu512_i32_i16']=1,['çarp_kırp_i16_u8']=1,['kırp_çift_i32_u8']=1,['çarp_kırp_indis4_i16_u8']=1}

local ikili_op={['+']='topla',['-']='cikar',['*']='carp',['&']='ve',['|']='veya',
  ['^']='xor',['<<']='sola',['>>']='saga',['/']='bol',['%']='kalan'}
local fikili_op={['+']='ftopla',['-']='fcikar',['*']='fcarp',['/']='fbol'}
local kiyas_op={['==']=1,['!=']=1,['<']=1,['<=']=1,['>']=1,['>=']=1}

function Y.kurucu(C)
  local B={C=C}

  function B.normal(f,b,v,tur)
    local n=C.sayisal[tur]
    if not n or n.float or n[1]==64 then return v end
    return Y.ek(f,b,{op='genislet',a=v,bit=n[1],isaretli=n[2] and true or false})
  end

  function B.yuva(f,boy,hiza)
    hiza=hiza or 8
    f.yuva=(f.yuva+hiza-1)//hiza*hiza
    local o=f.yuva
    f.yuva=f.yuva+boy
    return o
  end

  function B.bag_yuvasi(f,bag)
    if not bag.yb_yuva then bag.yb_yuva=B.yuva(f,8) end
    return bag.yb_yuva
  end

  function B.yuva_adres(f,b,ofset)
    return Y.ek(f,b,{op='yuva_adres',ofset=ofset})
  end

  function B.guvenli(e,derinlik)
    derinlik=(derinlik or 0)+1
    if derinlik>6 then return false end
    local k=e[1]
    if k=='num' or k=='real' or k=='string' then return true end
    if k=='var' then return true end
    if k=='neg' or k=='bitnot' then return B.guvenli(e[2],derinlik) end
    if k=='call' then
      local n=e[2]
      if C.sayisal[n] then return B.guvenli(e[3][1],derinlik) end
      if n=='boyut' or n=='adres' or n=='adres_bitleri' or n=='bit_gör'
         or n=='gör' or n=='dizi_gör' then
        for _,a in ipairs(e[3]) do if not B.guvenli(a,derinlik) then return false end end
        return true
      end
      if n=='seç' or n=='adres_ekle' or n=='bit_say' or n=='ilk_bit' or n=='son_bit'
         or n=='bayt_ters' or n=='bit_ters' then
        for _,a in ipairs(e[3]) do if not B.guvenli(a,derinlik) then return false end end
        return true
      end
      return false
    end
    if k=='field' or k=='index' or k=='ref' then return false end
    if k=='&&' or k=='||' then return false end
    local p=C.oncelik[k]
    if p and k~='/' and k~='%' then
      return B.guvenli(e[2],derinlik) and B.guvenli(e[3],derinlik)
    end
    return false
  end

  function B.alan_adresi(f,st,e)
    local taban=B.ifade(f,st,e[2])
    local adr
    if e.field.offset==0 then adr=taban
    else adr=Y.ek(f,st.b,{op='topla',a=taban,b=Y.sabit(f,e.field.offset)}) end
    local boy=e.field.boy
    if boy and not e.field.array then boy=math.min(boy,(B.bellek_turu(e.type))//8) end
    B.bolge_son=boy and {adres=adr,kok=taban,ofs=e.field.offset,boy=boy} or nil
    return adr
  end

  function B.indeks_adresi(f,st,e,genislik)
    local taban=B.ifade(f,st,e[2])
    local r=B.bolge_son
    if not (r and r.adres==taban and e[2][1]=='field' and e[2].field.array) then r=nil end
    local i=B.ifade(f,st,e[3])
    local o=i
    if genislik~=1 then
      o=Y.ek(f,st.b,{op='carp',a=i,b=Y.sabit(f,genislik)})
    end
    local adr=Y.ek(f,st.b,{op='topla',a=taban,b=o})
    B.bolge_son=r and {adres=adr,kok=r.kok,ofs=r.ofs,boy=r.boy} or nil
    return adr
  end

  function B.bolge_al(adres)
    local r=B.bolge_son
    if r and r.adres==adres then return {kok=r.kok,ofs=r.ofs,boy=r.boy} end
  end

  function B.bellek_turu(t)
    if C.sayisal[t] then return C.sayisal[t][1],(C.sayisal[t][2] and true or false),
      (C.sayisal[t].float and t or nil) end
    return 64,false,nil
  end

  function B.yukle(f,st,adres,t,sinif)
    local bit,isaretli,kf=B.bellek_turu(t)
    return Y.ek(f,st.b,{op='yukle',a=adres,bit=bit,isaretli=isaretli,
                        sinif=sinif or 'yigin',tur='i',bolge=B.bolge_al(adres)})
  end

  function B.sakla(f,st,adres,deger,t,sinif,bolge)
    local bit=B.bellek_turu(t)
    return Y.ek(f,st.b,{op='sakla',a=adres,b=deger,bit=bit,sinif=sinif or 'yigin',bolge=bolge})
  end

  function B.ifade(f,st,e)
    local b=st.b
    local k=e[1]
    if k=='num' then
      if (C.sayisal[e.type] or {}).float then
        local paket=string.pack(e.type=='f32' and '<f' or '<d',e[2])
        return Y.sabit(f,string.unpack(e.type=='f32' and '<I4' or '<i8',paket))
      end
      return Y.sabit(f,e[2])
    elseif k=='real' then
      local paket=string.pack(e.type=='f32' and '<f' or '<d',e[2])
      return Y.sabit(f,string.unpack(e.type=='f32' and '<I4' or '<i8',paket))
    elseif k=='string' then
      return Y.ek(f,b,{op='metin',s=e[2]})
    elseif k=='var' then
      if e.global then
        if e.global.direct then return Y.ek(f,b,{op='genel_adres',g=e.global}) end
        local a=Y.ek(f,b,{op='genel_adres',g=e.global})
        return B.yukle(f,st,a,e.type,'genel:'..e.global.name)
      elseif e.constant~=nil then

        if (C.sayisal[e.type] or {}).float then
          local paket=string.pack(e.type=='f32' and '<f' or '<d',e.constant)
          return Y.sabit(f,string.unpack(e.type=='f32' and '<I4' or '<i8',paket))
        end
        return Y.sabit(f,e.constant)
      else
        local bag=e.binding
        if bag.addressed then
          local a=B.yuva_adres(f,b,B.bag_yuvasi(f,bag))
          return B.yukle(f,st,a,e.type,'yigin')
        end
        return Y.oku(f,b,bag)
      end
    elseif k=='ref' then
      local l=e[2]
      if l[1]=='var' then
        if l.global then return Y.ek(f,b,{op='genel_adres',g=l.global}) end
        return B.yuva_adres(f,b,B.bag_yuvasi(f,l.binding))
      elseif l[1]=='field' then
        return B.alan_adresi(f,st,l)
      else
        local g=C.yapilar[l.type] and C.yapilar[l.type].size or C.sayisal[l.type][1]//8
        return B.indeks_adresi(f,st,l,g)
      end
    elseif k=='field' then
      if e.field.array then return B.alan_adresi(f,st,e) end
      return B.yukle(f,st,B.alan_adresi(f,st,e),e.type,'yigin')
    elseif k=='index' then
      if C.yapilar[e.element] then
        return B.indeks_adresi(f,st,e,C.yapilar[e.element].size)
      end
      local g=C.sayisal[e.element][1]//8
      return B.yukle(f,st,B.indeks_adresi(f,st,e,g),e.element,'yigin')
    elseif k=='neg' then
      local v=B.ifade(f,st,e[2])
      if (C.sayisal[e.type] or {}).float then
        return Y.ek(f,b,{op='fters',a=v,ft=e.type})
      end
      return B.normal(f,b,Y.ek(f,b,{op='tersle',a=v}),e.type)
    elseif k=='bitnot' then
      return B.normal(f,b,Y.ek(f,b,{op='bitnot',a=B.ifade(f,st,e[2])}),e.type)
    elseif k=='&&' or k=='||' then
      return B.kisa_devre(f,st,e)
    elseif k=='call' then
      return B.cagri(f,st,e)
    else
      return B.ikili(f,st,e)
    end
  end

  function B.ikili(f,st,e)
    local op=e[1]
    local iflo=(C.sayisal[e.operand] or {}).float
    local sol=B.ifade(f,st,e[2])
    local sag=B.ifade(f,st,e[3])
    local b=st.b
    if iflo then
      if fikili_op[op] then
        return Y.ek(f,b,{op=fikili_op[op],a=sol,b=sag,ft=e.operand})
      end
      return Y.ek(f,b,{op='fkiyas',a=sol,b=sag,iliski=op,ft=e.operand})
    end
    if kiyas_op[op] then
      local n=C.sayisal[e.operand]
      return Y.ek(f,b,{op='kiyas',a=sol,b=sag,iliski=op,
                       isaretsiz=(n and not n[2]) and true or false})
    end
    local n=C.sayisal[e.operand]
    local bit=n and n[1] or 64
    local isaretsiz=(n and not n[2]) and true or false
    if op=='>>' and bit<64 then
      sol=Y.ek(f,b,{op='genislet',a=sol,bit=bit,isaretli=false})
    end
    local d
    if op=='/' or op=='%' then
      d=Y.ek(f,b,{op=ikili_op[op],a=sol,b=sag,isaretsiz=isaretsiz})
    elseif op=='>>' then

      d=Y.ek(f,b,{op='saga',a=sol,b=sag,isaretsiz=true})
    else
      d=Y.ek(f,b,{op=ikili_op[op],a=sol,b=sag})
    end
    return B.normal(f,b,d,e.type)
  end

  function B.kisa_devre(f,st,e)
    local b=st.b
    if B.guvenli(e[2]) and B.guvenli(e[3]) then
      local x=B.mantiksal(f,st,e[2])
      local y=B.mantiksal(f,st,e[3])
      if e[1]=='&&' then return Y.ek(f,st.b,{op='ve',a=x,b=y}) end
      return Y.ek(f,st.b,{op='veya',a=x,b=y})
    end
    local sonuc={}
    local ikinci,son=Y.blok(f),Y.blok(f)
    local x=B.ifade(f,st,e[2])
    local xb=st.b
    local sifir=Y.sabit(f,0)
    local kx=Y.ek(f,xb,{op='kiyas',a=x,b=sifir,iliski='!='})
    Y.yaz(f,xb,sonuc,Y.sabit(f,e[1]=='&&' and 0 or 1))
    if e[1]=='&&' then
      Y.bitir(f,xb,{op='kosul',a=kx,dogru=ikinci,yanlis=son})
    else
      Y.bitir(f,xb,{op='kosul',a=kx,dogru=son,yanlis=ikinci})
    end
    Y.bagla(xb,ikinci); Y.bagla(xb,son)
    Y.muhurle(f,ikinci)
    st.b=ikinci
    local y=B.ifade(f,st,e[3])
    local yb=st.b
    local ky=Y.ek(f,yb,{op='kiyas',a=y,b=sifir,iliski='!='})
    Y.yaz(f,yb,sonuc,ky)
    Y.bitir(f,yb,{op='dal',hedef=son}); Y.bagla(yb,son)
    Y.muhurle(f,son)
    st.b=son
    return Y.oku(f,son,sonuc)
  end

  function B.mantiksal(f,st,e)
    local v=B.ifade(f,st,e)
    local t=f.d[v]
    if t.op=='kiyas' or t.op=='fkiyas' then return v end
    if t.op=='sabit' then return Y.sabit(f,t.s~=0 and 1 or 0) end
    return Y.ek(f,st.b,{op='kiyas',a=v,b=Y.sabit(f,0),iliski='!='})
  end

  local bellek_ilkel={bayt_oku={2,false,8,false},bayt_yaz={3,true,8,false},
    ['sayı_oku']={2,false,64,true},['sayı_yaz']={3,true,64,true}}

  function B.cagri(f,st,e)
    local n=e[2]
    local b=st.b

    if n=='seç' then return B.sec(f,st,e) end
    if n=='boyut' then return Y.sabit(f,e.size) end
    if n=='adres' or n=='adres_bitleri' then return B.ifade(f,st,e[3][1]) end
    if n=='gör' or n=='dizi_gör' then return B.ifade(f,st,e[3][2]) end
    if n=='bit_gör' then
      return B.normal(f,st.b,B.ifade(f,st,e[3][2]),e.type)
    end
    if n=='dizi' then
      local adet=e.count or e[3][1].constant or e[3][1][2]
      return B.yuva_adres(f,b,B.yuva(f,(adet+7)//8*8,16))
    end
    if n=='yerel' then return B.yuva_adres(f,b,B.yuva(f,(e.size+7)//8*8,16)) end
    if n=='yerel_dizi' then
      return B.yuva_adres(f,b,B.yuva(f,(e.size*e.count+7)//8*8,16))
    end
    if n=='yeni' then
      return B.dis_cagri(f,st,'bellek_ayır',{Y.sabit(f,e.size)})
    end
    if n=='yeni_dizi' then
      local uz=B.ifade(f,st,e[3][2])
      return B.t_cagri(f,st,'__t_array_alloc',{uz,Y.sabit(f,e.size)})
    end
    if n=='sil' then
      return B.dis_cagri(f,st,'bellek_bırak',{B.ifade(f,st,e[3][1])})
    end
    if n=='işlev_adresi' then
      return Y.ek(f,b,{op='islev_adres',ad=e[3][1][2]})
    end
    if n=='adres_ekle' then
      return Y.ek(f,b,{op='topla',a=B.ifade(f,st,e[3][1]),b=B.ifade(f,st,e[3][2])})
    end
    if n=='karekök' then
      return Y.ek(f,b,{op='fkarekok',a=B.ifade(f,st,e[3][1]),ft=e.type})
    end
    if C.sayisal[n] then return B.donusum(f,st,e) end

    local tek={bit_say='bit_say',ilk_bit='ilk_bit',son_bit='son_bit',
               bayt_ters='bayt_ters',bit_ters='bit_ters'}
    if tek[n] then
      return Y.ek(f,b,{op=tek[n],a=B.ifade(f,st,e[3][1])})
    end
    if n=='çarp_yüksek_u64' then
      return Y.ek(f,b,{op='carp_yuksek',a=B.ifade(f,st,e[3][1]),
                       b=B.ifade(f,st,e[3][2])})
    end
    if n=='işlemci_bekle' then
      Y.ek(f,b,{op='bekle'}); return Y.sabit(f,0)
    end
    if n=='öngetir' then
      Y.ek(f,b,{op='ongetir',a=B.ifade(f,st,e[3][1])}); return Y.sabit(f,0)
    end
    if n=='atomik_oku' or n=='atomik_yaz' or n=='atomik_ekle'
       or n=='atomik_kıyas_değiştir' then
      local a={}
      for i,x in ipairs(e[3]) do a[i]=B.ifade(f,st,x) end
      return Y.ek(f,b,{op='atomik',alt=n,a=a[1],b=a[2],c=a[3]})
    end

    local m=bellek_ilkel[n]
    local mtur,mislem=n:match('^([iuf]%d+)_(%a+)$')
    if n=='adres_oku' or n=='adres_yaz' then mtur='adres'; mislem=n:sub(7) end
    if m or ((C.sayisal[mtur] or mtur=='adres') and (mislem=='oku' or mislem=='yaz')) then
      local yazma,bit,olcek,isaretli,sinif
      if m then
        yazma=m[2]; bit=m[3]; olcek=m[4] and 8 or 1
        isaretli=false
      else
        yazma=(mislem=='yaz')
        if mtur=='adres' then bit=64; isaretli=false
        else bit=C.sayisal[mtur][1]; isaretli=C.sayisal[mtur][2] and true or false end
        olcek=bit//8
      end
      local taban=B.ifade(f,st,e[3][1])

      local bolge=B.bolge_al(taban)
      local i=B.ifade(f,st,e[3][2])
      local adres=taban
      local it=f.d[i]
      if it.op=='sabit' and it.s==0 then
        adres=taban
      else
        local o=i
        if olcek~=1 then o=Y.ek(f,st.b,{op='carp',a=i,b=Y.sabit(f,olcek)}) end
        adres=Y.ek(f,st.b,{op='topla',a=taban,b=o})
      end
      if yazma then
        local v=B.ifade(f,st,e[3][3])
        Y.ek(f,st.b,{op='sakla',a=adres,b=v,bit=bit,sinif='yigin',bolge=bolge})
        return v
      end
      local fl=(C.sayisal[mtur] or {}).float
      return Y.ek(f,st.b,{op='yukle',a=adres,bit=bit,isaretli=isaretli,
                          sinif='yigin',kf=fl and mtur or nil,bolge=bolge})
    end

    if Y.blob[n] then return B.blob_cagri(f,st,e) end

    if n=='çağır' then
      local hedef=B.ifade(f,st,e[3][1])
      local a={}
      for i=2,#e[3] do a[#a+1]=B.ifade(f,st,e[3][i]) end
      return Y.ek(f,st.b,{op='cagri',dolayli=hedef,args=a,
                          sonuc=e.callback.result})
    end
    if C.yerlesik[n] then
      local a={}
      for i,x in ipairs(e[3]) do a[i]=B.ifade(f,st,x) end
      return B.dis_cagri(f,st,n,a)
    end
    if C.bildirim[n] then
      local a={}
      for i,x in ipairs(e[3]) do a[i]=B.ifade(f,st,x) end
      return B.t_cagri(f,st,n,a)
    end
    C.hata('YB: bilinmeyen cagri '..tostring(n))
  end

  function B.t_cagri(f,st,ad,args)
    local d=C.bildirim[ad]
    return Y.ek(f,st.b,{op='cagri',ad=ad,args=args,sonuc=d and d[5] or 'i64'})
  end

  function B.dis_cagri(f,st,ad,args,gercek)
    local y=C.yerlesik[gercek or ad]
    if not y then C.hata('YB: yerlesik yok '..tostring(gercek or ad)) end
    return Y.ek(f,st.b,{op='cagri',dis=gercek or ad,args=args,
                        sonuc=y[4],abi=y[5],indeks=y[1]})
  end

  function B.donusum(f,st,e)
    local hedef=e[2]
    local kaynak=e[3][1].type
    local kf=(C.sayisal[kaynak] or {}).float
    local hf=C.sayisal[hedef].float
    local v=B.ifade(f,st,e[3][1])
    local b=st.b
    if kf and hf then
      if kaynak~=hedef then v=Y.ek(f,b,{op='f2f',a=v,kf=kaynak,hf=hedef}) end
      return v
    elseif hf then
      return Y.ek(f,b,{op='i2f',a=v,hf=hedef,isaretsiz=(kaynak=='u64')})
    elseif kf then
      return B.normal(f,b,Y.ek(f,b,{op='f2i',a=v,kf=kaynak,isaretsiz=(hedef=='u64')}),hedef)
    end
    return B.normal(f,b,v,hedef)
  end

  function B.sec(f,st,e)
    local c,x,y=e[3][1],e[3][2],e[3][3]
    if B.guvenli(x) and B.guvenli(y) then
      local kv=B.mantiksal(f,st,c)
      local xv=B.ifade(f,st,x)
      local yv=B.ifade(f,st,y)
      return Y.ek(f,st.b,{op='sec',a=kv,b=xv,c=yv})
    end
    local sonuc={}
    local db,yb2,son=Y.blok(f),Y.blok(f),Y.blok(f)
    B.kosula_dal(f,st,c,db,yb2)
    Y.muhurle(f,db); Y.muhurle(f,yb2)
    st.b=db
    local xv=B.ifade(f,st,x); Y.yaz(f,st.b,sonuc,xv)
    Y.bitir(f,st.b,{op='dal',hedef=son}); Y.bagla(st.b,son)
    st.b=yb2
    local yv=B.ifade(f,st,y); Y.yaz(f,st.b,sonuc,yv)
    Y.bitir(f,st.b,{op='dal',hedef=son}); Y.bagla(st.b,son)
    Y.muhurle(f,son)
    st.b=son
    return Y.oku(f,son,sonuc)
  end

  function B.blob_cagri(f,st,e)
    local a={}
    for i,x in ipairs(e[3]) do a[i]=B.ifade(f,st,x) end
    return Y.ek(f,st.b,{op='ic',ad=e[2],args=a,dugum=e})
  end

  function B.git(f,st,hedef)
    if st.b.bitti then return end
    Y.bitir(f,st.b,{op='dal',hedef=hedef}); Y.bagla(st.b,hedef)
  end

  function B.temizle(f,st,ilk)
    for i=#st.temizlik,ilk,-1 do
      local liste=st.temizlik[i]
      for j=#liste,1,-1 do B.govde(f,st,liste[j],true) end
    end
  end

  function B.govde(f,st,liste,ictemizlik)
    st.temizlik[#st.temizlik+1]={}
    for _,n in ipairs(liste) do
      if st.b.bitti then break end
      B.deyim(f,st,n)
    end
    if not st.b.bitti then B.temizle(f,st,#st.temizlik) end
    st.temizlik[#st.temizlik]=nil
  end

  function B.deyim(f,st,n)
    local k=n[1]
    if k=='scope' then B.govde(f,st,n[2])
    elseif k=='defer' then
      local liste=st.temizlik[#st.temizlik]; liste[#liste+1]=n[2]
    elseif k=='eval' then B.ifade(f,st,n[2])
    elseif k==':=' then
      local v=B.ifade(f,st,n[3])
      local bag=n.binding
      if bag.addressed then
        B.sakla(f,st,B.yuva_adres(f,st.b,B.bag_yuvasi(f,bag)),v,'i64')
      else
        Y.yaz(f,st.b,bag,v)
      end
    elseif k=='=' then
      local v=B.ifade(f,st,n[3])
      if n.global then
        local a=Y.ek(f,st.b,{op='genel_adres',g=n.global})
        Y.ek(f,st.b,{op='sakla',a=a,b=v,bit=B.bellek_turu(n.global.type),
                     sinif='genel:'..n.global.name})
      else
        local bag=n.binding
        if bag.addressed then
          B.sakla(f,st,B.yuva_adres(f,st.b,B.bag_yuvasi(f,bag)),v,'i64')
        else
          Y.yaz(f,st.b,bag,v)
        end
      end
    elseif k=='store' then
      local l=n[2]
      local adres,tur
      if l[1]=='field' then adres=B.alan_adresi(f,st,l); tur=l.type
      else
        local g=C.sayisal[l.element][1]//8
        adres=B.indeks_adresi(f,st,l,g); tur=l.element
      end
      local bolge=B.bolge_al(adres)
      local v=B.ifade(f,st,n[3])
      B.sakla(f,st,adres,v,tur,nil,bolge)
    elseif k=='update' then
      B.guncelle(f,st,n)
    elseif k=='return' then
      local v=B.ifade(f,st,n[2])
      B.temizle(f,st,1)
      if not st.b.bitti then Y.bitir(f,st.b,{op='don',a=v}) end
    elseif k=='kır' then
      local d=st.dongu[#st.dongu]
      B.temizle(f,st,d.derinlik+1); B.git(f,st,d.son)
    elseif k=='sürdür' then
      local d=st.dongu[#st.dongu]
      B.temizle(f,st,d.derinlik+1); B.git(f,st,d.adim)
    elseif k=='if' then B.kosul_deyimi(f,st,n)
    elseif k=='while' then B.dongu(f,st,n)
    else C.hata('YB: bilinmeyen deyim '..tostring(k)) end
  end

  function B.guncelle(f,st,n)
    local l=n[2]; local t=n.type
    local op=ikili_op[n[4]]
    local sn=C.sayisal[t]
    local isaretsiz=(sn and not sn[2]) and true or false

    local fop=sn and sn.float and fikili_op[n[4]]
    if sn and sn.float and not fop then C.hata('YB: kayan noktali bilesik atama '..tostring(n[4])) end
    local function hesapla(eski,sag)
      if fop then return Y.ek(f,st.b,{op=fop,a=eski,b=sag,ft=t}) end
      if n[4]=='>>' and sn[1]<64 then
        eski=Y.ek(f,st.b,{op='genislet',a=eski,bit=sn[1],isaretli=not isaretsiz})
      end
      return B.normal(f,st.b,Y.ek(f,st.b,{op=op,a=eski,b=sag,isaretsiz=isaretsiz}),t)
    end
    if l[1]=='var' and not l.global and not l.binding.addressed then
      local eski=Y.oku(f,st.b,l.binding)
      local sag=B.ifade(f,st,n[3])
      Y.yaz(f,st.b,l.binding,hesapla(eski,sag))
      return
    end
    local adres,sinif
    if l[1]=='var' and l.global then
      adres=Y.ek(f,st.b,{op='genel_adres',g=l.global}); sinif='genel:'..l.global.name
    elseif l[1]=='var' then
      adres=B.yuva_adres(f,st.b,B.bag_yuvasi(f,l.binding)); sinif='yigin'
    elseif l[1]=='field' then
      adres=B.alan_adresi(f,st,l); sinif='yigin'
    else
      adres=B.indeks_adresi(f,st,l,C.sayisal[l.element][1]//8); sinif='yigin'
    end
    local bit=B.bellek_turu(t)
    local bolge=(l[1]=='field' or l[1]=='index') and B.bolge_al(adres) or nil
    local eski=Y.ek(f,st.b,{op='yukle',a=adres,bit=bit,
      isaretli=(sn and sn[2]) and true or false,sinif=sinif,bolge=bolge})
    local sag=B.ifade(f,st,n[3])
    Y.ek(f,st.b,{op='sakla',a=adres,b=hesapla(eski,sag),bit=bit,sinif=sinif,bolge=bolge})
  end

  Y.aralik_ok=os.getenv('YB_ARALIK')~='0'
  function B.aralik_kosulu(f,st,e)
    if not Y.aralik_ok or (C.opt or 2)==0 then return nil end
    local function parca(x)
      if type(x)~='table' then return nil end
      local o=x[1]
      if (o=='<' or o=='<=' or o=='>' or o=='>=') and type(x[2])=='table' and x[2][1]=='var'
         and type(x[3])=='table' and x[3][1]=='num' and math.type(x[3][2])=='integer'
         and not (C.sayisal[x[2].type] or {}).float and (x[2].binding or x[2].global) then
        return x[2],o,x[3][2]
      end
    end
    local v1,o1,c1=parca(e[2]); local v2,o2,c2=parca(e[3])
    if not v1 or not v2 then return nil end
    local ayni=(v1.binding and v1.binding==v2.binding) or (v1.global and v1.global==v2.global)
    if not ayni then return nil end
    local sn=C.sayisal[v1.type]
    if not sn then return nil end
    local isaretsiz=not sn[2]

    local function alt(o,c) if o=='>=' then return c elseif o=='>' then return c+1 end end
    local function ust(o,c) if o=='<' then return c elseif o=='<=' then return c+1 end end
    local a,b,ters
    if e[1]=='&&' then
      a=alt(o1,c1) or alt(o2,c2); b=ust(o1,c1) or ust(o2,c2)
      if not (alt(o1,c1) and ust(o2,c2)) and not (alt(o2,c2) and ust(o1,c1)) then return nil end
      ters=false
    else

      local function ters_alt(o,c) if o=='<' then return c elseif o=='<=' then return c+1 end end
      local function ters_ust(o,c) if o=='>=' then return c elseif o=='>' then return c+1 end end
      a=ters_alt(o1,c1) or ters_alt(o2,c2); b=ters_ust(o1,c1) or ters_ust(o2,c2)
      if not (ters_alt(o1,c1) and ters_ust(o2,c2)) and not (ters_alt(o2,c2) and ters_ust(o1,c1)) then return nil end
      ters=true
    end
    if not a or not b or b<a then return nil end
    if isaretsiz and a<0 then return nil end
    local x=B.ifade(f,st,v1)
    if sn[1]<64 and not isaretsiz then x=Y.ek(f,st.b,{op='genislet',a=x,bit=sn[1],isaretli=true}) end
    local t=x
    if a~=0 then t=Y.ek(f,st.b,{op='cikar',a=x,b=Y.sabit(f,a)}) end
    return Y.ek(f,st.b,{op='kiyas',a=t,b=Y.sabit(f,b-a),iliski=ters and '>=' or '<',isaretsiz=true})
  end
  function B.kosula_dal(f,st,e,evet,hayir)
    local op=e[1]
    local rk=(op=='&&' or op=='||') and B.aralik_kosulu(f,st,e)
    if rk then
      Y.bitir(f,st.b,{op='kosul',a=rk,dogru=evet,yanlis=hayir})
      Y.bagla(st.b,evet);Y.bagla(st.b,hayir)
      return
    end
    if C.opt>0 and (op=='&&' or op=='||') then
      local ara=Y.blok(f)
      if op=='&&' then B.kosula_dal(f,st,e[2],ara,hayir)
      else B.kosula_dal(f,st,e[2],evet,ara) end
      Y.muhurle(f,ara);st.b=ara
      B.kosula_dal(f,st,e[3],evet,hayir)
    elseif C.opt>0 and (op=='==' or op=='!=') and e[3][1]=='num' and e[3][2]==0
           and not (C.sayisal[e[2].type] or {}).float then
      if op=='==' then B.kosula_dal(f,st,e[2],hayir,evet)
      else B.kosula_dal(f,st,e[2],evet,hayir) end
    else
      local v=B.mantiksal(f,st,e)
      Y.bitir(f,st.b,{op='kosul',a=v,dogru=evet,yanlis=hayir})
      Y.bagla(st.b,evet);Y.bagla(st.b,hayir)
    end
  end

  function B.kosul_deyimi(f,st,n)
    local db,son=Y.blok(f),Y.blok(f)
    local yb=n[4] and Y.blok(f) or son
    B.kosula_dal(f,st,n[2],db,yb)
    Y.muhurle(f,db)
    st.b=db; B.govde(f,st,n[3]); B.git(f,st,son)
    if n[4] then
      Y.muhurle(f,yb)
      st.b=yb; B.govde(f,st,n[4]); B.git(f,st,son)
    end
    Y.muhurle(f,son)
    st.b=son
    if #son.oncul==0 then son.bitti=true end
  end

  Y.acma_ok=os.getenv('YB_ACMA')~='0'
  Y.dongu_ters=os.getenv('YB_DONGU_TERS')=='1'
  Y.acma_siniri=tonumber(os.getenv('YB_ACMA_SINIR') or '160')
  Y.acma_yineleme=tonumber(os.getenv('YB_ACMA_YINELEME') or '16')
  function B.dongu_ac(f,st,n)
    if not Y.acma_ok or (C.opt or 2)==0 then return false end
    local c=n[2]
    if type(c)~='table' or (c[1]~='<' and c[1]~='<=' and c[1]~='!=') then return false end
    local v,lim=c[2],c[3]
    if type(v)~='table' or v[1]~='var' or not v.binding or v.global or v.binding.addressed then return false end
    if type(lim)~='table' or lim[1]~='num' or math.type(lim[2])~='integer' then return false end
    local bag=v.binding
    local adim=n.step
    if type(adim)~='table' or #adim~=1 then return false end
    local u=adim[1]
    if u[1]~='update' or u[4]~='+' or type(u[2])~='table' or u[2][1]~='var' or u[2].binding~=bag
       or type(u[3])~='table' or u[3][1]~='num' or math.type(u[3][2])~='integer' or u[3][2]<=0 then return false end
    local s=u[3][2]
    local ilk=Y.oku(f,st.b,bag)
    local it=f.d[ilk]
    if not it or it.op~='sabit' then return false end
    local c0,N=it.s,lim[2]
    local sayi=0
    local deg=c0
    local degerler={}
    while true do
      local devam
      if c[1]=='<' then devam=deg<N elseif c[1]=='<=' then devam=deg<=N else devam=deg~=N end
      if not devam then break end
      sayi=sayi+1; degerler[sayi]=deg
      if sayi>Y.acma_yineleme then return false end
      deg=deg+s
    end
    if sayi==0 then return false end

    local dugum=0; local uygun=true
    local function gez(x,d)
      if type(x)~='table' or not uygun then return end
      dugum=dugum+1
      if dugum>Y.acma_siniri then uygun=false; return end
      local k=x[1]
      if k=='kır' or k=='sürdür' or k=='defer' then uygun=false; return end
      if (k=='=' or k==':=') and x.binding==bag then uygun=false; return end
      if (k=='update' or k=='ref') and type(x[2])=='table' and x[2].binding==bag then uygun=false; return end
      for kk,y in pairs(x) do if type(y)=='table' and kk~='binding' and kk~='field' and kk~='global' then gez(y,d+1) end end
    end
    gez(n[3],0)
    if not uygun or dugum*sayi>Y.acma_siniri*2 then return false end
    for _,dv in ipairs(degerler) do
      if st.b.bitti then break end
      Y.yaz(f,st.b,bag,Y.sabit(f,dv))
      B.govde(f,st,n[3])
    end
    if not st.b.bitti then Y.yaz(f,st.b,bag,Y.sabit(f,deg)) end
    return true
  end

  function B.dongu(f,st,n)
    if B.dongu_ac(f,st,n) then return end
    if Y.dongu_ters and (C.opt or 2)>0 then

      local giris_k,on,govde,adim,alt,son=Y.blok(f),Y.blok(f),Y.blok(f),Y.blok(f),Y.blok(f),Y.blok(f)
      B.git(f,st,giris_k)
      Y.muhurle(f,giris_k)
      st.b=giris_k
      B.kosula_dal(f,st,n[2],on,son)
      Y.muhurle(f,on); on.on_blok=true
      st.b=on; B.git(f,st,govde)
      st.dongu[#st.dongu+1]={adim=adim,son=son,derinlik=#st.temizlik}
      st.b=govde; B.govde(f,st,n[3]); B.git(f,st,adim)
      st.dongu[#st.dongu]=nil
      Y.muhurle(f,adim)
      st.b=adim
      if n.step then B.govde(f,st,n.step) end
      B.git(f,st,alt)
      Y.muhurle(f,alt)
      st.b=alt
      B.kosula_dal(f,st,n[2],govde,son)
      Y.muhurle(f,govde)
      Y.muhurle(f,son)
      st.b=son
      if #son.oncul==0 then son.bitti=true end
      return
    end
    local kosul,govde,adim,son=Y.blok(f),Y.blok(f),Y.blok(f),Y.blok(f)
    B.git(f,st,kosul)
    st.b=kosul
    B.kosula_dal(f,st,n[2],govde,son)
    Y.muhurle(f,govde)
    st.dongu[#st.dongu+1]={adim=adim,son=son,derinlik=#st.temizlik}
    st.b=govde; B.govde(f,st,n[3]); B.git(f,st,adim)
    st.dongu[#st.dongu]=nil
    Y.muhurle(f,adim)
    st.b=adim
    if n.step then B.govde(f,st,n.step) end
    B.git(f,st,kosul)
    Y.muhurle(f,kosul)
    Y.muhurle(f,son)
    st.b=son
    if #son.oncul==0 then son.bitti=true end
  end

  function B.kur(fn)
    local f=Y.islev(fn[1])
    f.ast=fn
    local giris=Y.blok(f)
    giris.muhurlu=true
    local st={b=giris,dongu={},temizlik={}}
    f.param_sayisi=#fn[2]
    for i,ad in ipairs(fn[2]) do
      local bag=fn.params[i]
      local p=Y.ek(f,giris,{op='param',sira=i,tur='i'})
      if bag.addressed then
        B.sakla(f,st,B.yuva_adres(f,giris,B.bag_yuvasi(f,bag)),p,'i64')
      else
        Y.yaz(f,giris,bag,p)
      end
    end
    B.govde(f,st,fn[3])
    if not st.b.bitti then
      Y.bitir(f,st.b,{op='don',a=Y.sabit(f,0)})
    end
    for _,b in ipairs(f.bloklar) do
      if not b.muhurlu then Y.muhurle(f,b) end
      if not b.bitti then Y.bitir(f,b,{op='don',a=Y.sabit(f,0)}) end
    end
    return f
  end

  return B
end

function Y.yaz_deger(f,id)
  local t=f.d[id]
  if not t then return '?'..tostring(id) end
  local p={}
  local function e(x) p[#p+1]=x end
  if t.op=='sabit' then return string.format('%%%d = %d',id,t.s) end
  e(string.format('%%%d = %s',id,t.op))
  if t.op=='phi' then
    local g={}
    for _,x in ipairs(t.girdi or {}) do g[#g+1]=string.format('B%d:%%%d',x[1].no,x[2]) end
    e(' '..table.concat(g,' '))
  else
    if t.a then e(' %'..t.a) end
    if t.b then e(' %'..t.b) end
    if t.c then e(' %'..t.c) end
  end
  if t.iliski then e(' ['..t.iliski..(t.isaretsiz and ' u' or '')..']') end
  if t.bit then e(' :'..t.bit..(t.isaretli and 's' or 'u')) end
  if t.sinif then e(' @'..t.sinif) end
  if t.ofset then e(' +'..t.ofset) end
  if t.ad then e(' <'..t.ad..'>') end
  if t.dis then e(' dis<'..t.dis..'>') end
  if t.g then e(' g<'..t.g.name..'>') end
  if t.args then
    local g={}
    for _,x in ipairs(t.args) do g[#g+1]='%'..x end
    e('('..table.concat(g,',')..')')
  end
  if t.hedef then e(' -> B'..t.hedef.no) end
  if t.dogru then e(' ? B'..t.dogru.no..' : B'..t.yanlis.no) end
  return table.concat(p)
end

function Y.dokum(f)
  local s={string.format('islev %s  (%d deger, %d blok, %d bayt yuva)',
                         f.ad,f.n,#f.bloklar,f.yuva)}
  for _,b in ipairs(f.bloklar) do
    local o={}
    for _,x in ipairs(b.oncul) do o[#o+1]='B'..x.no end
    s[#s+1]=string.format('B%d:  <- %s',b.no,table.concat(o,' '))
    for _,id in ipairs(b.k) do s[#s+1]='    '..Y.yaz_deger(f,id) end
  end
  return table.concat(s,'\n')
end

function Y.istatistik(f)
  local say={}
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local o=f.d[id].op; say[o]=(say[o] or 0)+1
    end
  end
  return say
end

Y.anlik_ikili={topla=1,cikar=1,ve=1,veya=1,xor=1,sola=1,saga=1,kiyas=1}

function Y.kopyalari_coz(f)
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.a then t.a=Y.coz(f,t.a) end
      if t.b then t.b=Y.coz(f,t.b) end
      if t.c then t.c=Y.coz(f,t.c) end
      if t.args then for i,x in ipairs(t.args) do t.args[i]=Y.coz(f,x) end end
      if t.dolayli then t.dolayli=Y.coz(f,t.dolayli) end
      if t.girdi then for _,g in ipairs(t.girdi) do g[2]=Y.coz(f,g[2]) end end
    end
  end
  for _,b in ipairs(f.bloklar) do
    local y={}
    for _,id in ipairs(b.k) do if f.d[id].op~='kopya' then y[#y+1]=id end end
    b.k=y
  end
end

function Y.kullanim(f)
  local u={}
  for i=1,f.n do u[i]=0 end
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      local function s(x) if x then u[x]=(u[x] or 0)+1 end end
      if t.op=='phi' then for _,g in ipairs(t.girdi) do s(g[2]) end
      else s(t.a); s(t.b); s(t.c) end
      if t.args then for _,x in ipairs(t.args) do s(x) end end
      if t.dolayli then s(t.dolayli) end
    end
  end
  f.u=u
  return u
end

function Y.olu_ele(f)
  local degisti=true
  while degisti do
    degisti=false
    local u=Y.kullanim(f)
    for _,b in ipairs(f.bloklar) do
      local y={}
      for _,id in ipairs(b.k) do
        local t=f.d[id]
        if (Y.saf[t.op] or t.op=='phi') and u[id]==0 then
          if t.op=='sabit' and f.sabitler[tostring(t.s)]==id then f.sabitler[tostring(t.s)]=nil end
          degisti=true
        else y[#y+1]=id end
      end
      b.k=y
    end
  end
end

function Y.sirala(f,sicaklik)
  local gorulen,sira={},{}

  for _,b in ipairs(f.bloklar) do b.sira=nil end
  local function gez(b)
    if gorulen[b] then return end
    gorulen[b]=true
    local t=f.d[b.son]
    local ardil={}
    if t then
      if t.op=='dal' then ardil={t.hedef}
      elseif t.op=='kosul' then
        if sicaklik then
          local sd,sy=sicaklik(b,t.dogru),sicaklik(b,t.yanlis)
          if sy>sd then ardil={t.dogru,t.yanlis} else ardil={t.yanlis,t.dogru} end
        else ardil={t.yanlis,t.dogru} end
      end
    end
    for _,a in ipairs(ardil) do gez(a) end
    sira[#sira+1]=b
  end
  gez(f.bloklar[1])
  local n=#sira
  local d={}
  for i=n,1,-1 do d[#d+1]=sira[i] end
  for i,b in ipairs(d) do b.sira=i end
  f.duz=d

  local y={}
  for _,b in ipairs(f.bloklar) do if b.sira then y[#y+1]=b end end
  f.bloklar=y
  for _,b in ipairs(f.bloklar) do
    local o={}
    for _,x in ipairs(b.oncul) do if x.sira then o[#o+1]=x end end
    b.oncul=o

    for _,id in ipairs(b.k) do
      local p=f.d[id]
      if p.op~='phi' then break end
      local g2={}
      for _,g in ipairs(p.girdi) do if g[1].sira then g2[#g2+1]=g end end
      p.girdi=g2
    end
  end
  return d
end

Y.sonucsuz={sakla=1,dal=1,kosul=1,don=1,ongetir=1,bekle=1,tuzak=1}

function Y.sabit_maliyet(v)
  local sifir,bir=0,0
  for i=0,3 do
    local c=(v>>(i*16))&65535
    if c~=0 then sifir=sifir+1 end
    if c~=65535 then bir=bir+1 end
  end
  local n=math.min(sifir,bir)
  return n<1 and 1 or n
end

function Y.remat(f,id)
  local t=f.d[id]
  return t.op=='sabit' and not t.kayitli
end

Y.sabit_tek=tonumber(os.getenv('YB_SABIT_TEK') or '')
local function carp_ayrisir(c)
  if not c or c<3 then return false end
  if (c&(c-1))==0 or ((c-1)&(c-2))==0 then return true end
  local a=0
  while c%2==0 do c=c//2; a=a+1 end
  local m=c-1
  if m>0 and (m&(m-1))==0 then return true end
  local p=c+1
  if p>=4 and (p&(p-1))==0 then
    local b=0; while (1<<b)~=p do b=b+1 end
    if a+b<64 then return true end
  end
  return false
end
function Y.sabit_kayitlari(f,H,E)
  local liste={}
  local x64=H and H.x64
  local derin=f.dongu_derin or {}
  local gercek,dongu={},{}
  local function ekle_kul(id,b)
    gercek[id]=(gercek[id] or 0)+1
    local t=f.d[id]
    if t and t.blok and (derin[b.no] or 0)>(derin[t.blok.no] or 0) then dongu[id]=true end
  end
  local function anlik_katlanir(u,id,pos,v)
    local op=u.op
    if op=='phi' or op=='cagri' or op=='ic' or op=='don' then return true end
    if x64 then
      if pos=='b' and v>=-2147483648 and v<=2147483647
         and (op=='topla' or op=='cikar' or op=='ve' or op=='veya' or op=='xor' or op=='kiyas' or op=='carp' or op=='sakla') then
        return true
      end
      if pos=='b' and (op=='sola' or op=='saga') then return true end
      return false
    else
      if pos=='b' then
        if (op=='topla' or op=='cikar') and v>-16777216 and v<16777216 then return true end
        if op=='kiyas' and v>-4096 and v<4096 then return true end
        if (op=='ve' or op=='veya' or op=='xor') and E and E.mantik_anlik and E.mantik_anlik(v) then return true end
        if (op=='sola' or op=='saga') and v>=0 and v<64 then return true end
        if op=='carp' and ((v>0 and (v&(v-1))==0) or (Y.carp_ayir and carp_ayrisir(v))) then return true end
        if (op=='sakla' or op=='sec') and v==0 then return true end
      elseif pos=='c' and op=='sec' and v==0 then return true
      elseif pos=='a' and u.kaydir and v==0 then return true end
      return false
    end
  end
  for _,b in ipairs(f.duz) do
    for _,uid in ipairs(b.k) do
      local u=f.d[uid]
      if u.op~='sabit' and u.op~='phi' then
        local function bak(x,pos)
          if not x then return end
          local s=f.d[x]
          if s and s.op=='sabit' and not anlik_katlanir(u,x,pos,s.s) then ekle_kul(x,b) end
        end
        bak(u.a,'a'); bak(u.b,'b'); bak(u.c,'c')
        if u.dolayli then bak(u.dolayli,'d') end
      end
    end
  end
  for id=1,f.n do
    local t=f.d[id]
    if t and t.op=='sabit' and f.ara[id] then
      local v=t.s
      local pahali=x64 and (v<-2147483648 or v>2147483647) or (not x64 and Y.sabit_maliyet(v)>=2)
      local n=gercek[id] or 0
      if (pahali and (n>=2 or dongu[id])) or (Y.sabit_tek and v~=0 and n>=Y.sabit_tek) then
        t.kayitli=true; liste[#liste+1]=id
      end
    end
  end
  f.sabit_liste=liste
end

function Y.gruplar(f,H)
  local grup,n={},0
  local function bul(x) while grup[x] and grup[x]~=x do x=grup[x] end; return x end
  local function birlestir(a,b)
    a=bul(a); b=bul(b)
    if a~=b then grup[b]=a end
  end
  for _,b in ipairs(f.duz) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op=='phi' then
        grup[id]=grup[id] or id
        for _,g in ipairs(t.girdi) do
          if f.ara[g[2]] then grup[g[2]]=grup[g[2]] or g[2]; birlestir(id,g[2]) end
        end
      end
    end
  end
  f.grup_bul=bul

  local abi={}
  for _,b in ipairs(f.duz) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op=='cagri' and t.args then
        for i,x in ipairs(t.args) do
          if H.abi[i] and f.ara[x] then abi[bul(x)]=abi[bul(x)] or H.abi[i] end
        end
      elseif t.op=='param' and H.abi[t.sira] and f.ara[id] then
        abi[bul(id)]=abi[bul(id)] or H.abi[t.sira]
      end
    end
  end
  f.abi_tercih=abi
end

function Y.kiyas_cogalt(f,H)
  local sec_ok=not (H and H.sec_kaynastirma_yok)
  local u=Y.kullanim(f)
  local degisti=false
  for _,b in ipairs(f.bloklar) do
    local yeni={}
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if (t.op=='kosul' or (t.op=='sec' and sec_ok)) and t.a then
        local c=f.d[t.a]
        local onceki=yeni[#yeni] and f.d[yeni[#yeni]]
        if c and c.op=='kiyas' and t.op=='sec' and onceki and onceki.op=='sec'
           and onceki.cogul==t.a then

          local k=onceki.a
          f.d[k].kaynasik=true; onceki.kaynasik_kiyas=k
          u[t.a]=u[t.a]-1; t.cogul=t.a; t.a=k; t.kaynasik_kiyas=k; t.bayrak_yeniden=true
          degisti=true
        elseif c and c.op=='kiyas' and ((u[t.a]>1 and (t.op=='sec' or yeni[#yeni]~=t.a)) or (c.blok~=b and yeni[#yeni]~=t.a)) then
          f.n=f.n+1
          local k={}
          for anahtar,v in pairs(c) do k[anahtar]=v end
          k.id=f.n; k.blok=b; f.d[f.n]=k; yeni[#yeni+1]=f.n
          u[t.a]=u[t.a]-1; u[f.n]=1; t.cogul=t.a; t.a=f.n; degisti=true
        elseif c and c.op=='kiyas' and u[t.a]==1 and c.blok==b and yeni[#yeni]~=t.a then

          for j=#yeni,1,-1 do
            if yeni[j]==t.a then table.remove(yeni,j); yeni[#yeni+1]=t.a; break end
          end
        end
      end
      yeni[#yeni+1]=id
    end
    b.k=yeni
  end
  if degisti then Y.olu_ele(f) end
end

function Y.kaynastir(f,H)
  local u=Y.kullanim(f)
  local sec_ok=not (H and H.sec_kaynastirma_yok)
  for _,b in ipairs(f.bloklar) do
    for i,id in ipairs(b.k) do
      local t=f.d[id]
      if (t.op=='kosul' or (t.op=='sec' and sec_ok)) and t.a then
        local c=f.d[t.a]
        if c and (c.op=='kiyas' or (c.op=='fkiyas' and not H.x64)) and u[t.a]==1
           and c.blok==b and b.k[i-1]==t.a then
          c.kaynasik=true; t.kaynasik_kiyas=t.a
        end
      end
    end
  end
end

function Y.yuk_kaynastir(f,H)
  if not H.yuk_katlama then return end
  local u=Y.kullanim(f)
  local uygun={topla=1,cikar=1,ve=1,veya=1,xor=1,kiyas=1,carp=1}
  local degismeli={topla=1,ve=1,veya=1,xor=1,carp=1}
  local function sb(id) local t=id and f.d[id]; if t and t.op=='sabit' then return t.s end end
  for _,b in ipairs(f.bloklar) do
    for i,id in ipairs(b.k) do
      local t=f.d[id]
      if uygun[t.op] and i>1 then
        if t.b and b.k[i-1]==t.b then
          local y=f.d[t.b]
          if y.op=='yukle' and u[t.b]==1 and y.bit==64 and not y.kaynasik then
            y.kaynasik=true; t.kaynasik_yuk=t.b
          end
        elseif t.a and b.k[i-1]==t.a then
          local y=f.d[t.a]
          if y.op=='yukle' and u[t.a]==1 and not y.kaynasik then
            local sv=sb(t.b)
            if degismeli[t.op] and y.bit==64 and not sv then
              t.a,t.b=t.b,t.a
              y.kaynasik=true; t.kaynasik_yuk=t.b
            elseif t.op=='kiyas' then
              local ok=false
              if y.bit==64 then
                ok=(not sv) or (sv>=-2147483648 and sv<=2147483647)
              elseif y.bit==32 and sv then
                if y.isaretli and not t.isaretsiz and sv>=-2147483648 and sv<=2147483647 then ok=true
                elseif not y.isaretli and (t.iliski=='==' or t.iliski=='!=' or t.isaretsiz) and sv>=0 and sv<=2147483647 then ok=true end
              elseif y.bit==8 and sv and (t.iliski=='==' or t.iliski=='!=') then
                if (not y.isaretli and sv>=0 and sv<=255) or (y.isaretli and sv>=-128 and sv<=127) then ok=true end
              end
              if ok then y.kaynasik=true; t.kaynasik_yuk=t.a; t.kaynasik_yuk_a=true end
            end
          end
        end
      end
    end
  end
end

function Y.x64_birlestir(f,H)
  if not H.x64 or os.getenv('YB_X64_BIRLESTIR')=='0' then return end
  local u=Y.kullanim(f)
  local function sb(id) local t=f.d[id]; if t and t.op=='sabit' then return t.s end end
  local bellek_yaz={sakla=1,cagri=1,ic=1,atomik=1,bkopya=1,bsifir=1}
  local function yuk_guvenli(b,vid,tid)
    local bas=false
    for _,kid in ipairs(b.k) do
      if kid==tid then return bas end
      if bas and bellek_yaz[f.d[kid].op] then return false end
      if kid==vid then bas=true end
    end
    return false
  end
  local function uygun(p,b,yuk_ok)
    local t=f.d[p]
    return t and t.blok==b and u[p]==1 and not t.kaynasik and (yuk_ok or not t.kaynasik_yuk) and not t.tst and not t.tst_bit and not t.blsr and not t.andn and not t.bitop
  end
  local function bir_kaydir(id,b)
    local q=f.d[id]
    return q and q.op=='sola' and sb(q.a)==1 and q.b and not sb(q.b) and uygun(id,b) and q.b
  end
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op=='kiyas' and t.b and sb(t.b)==0 and (t.iliski=='==' or t.iliski=='!=') and not t.kaynasik_yuk
         and t.a and uygun(t.a,b,true) and f.d[t.a].op=='ve' and f.d[t.a].a and f.d[t.a].b
         and (not f.d[t.a].kaynasik_yuk or yuk_guvenli(b,t.a,id)) then
        local v=f.d[t.a]
        v.kaynasik=true; t.tst=t.a; t.kaynasik_ek={t.a}
        if Y.bit_sina and not v.kaynasik_yuk then
          local x,y=v.a,v.b
          local bb=bir_kaydir(y,b)
          if not bb then bb=bir_kaydir(x,b); if bb then x,y=y,x end end
          if bb then f.d[y].kaynasik=true; t.tst_bit={x,bb}; t.kaynasik_ek={t.a,y} end
        end
      elseif (t.op=='kosul' or (t.op=='sec' and not H.sec_kaynastirma_yok)) and not t.kaynasik_kiyas
         and t.a and uygun(t.a,b,true) and f.d[t.a].op=='ve' and f.d[t.a].a and f.d[t.a].b
         and (not f.d[t.a].kaynasik_yuk or yuk_guvenli(b,t.a,id)) then
        local v=f.d[t.a]
        v.kaynasik=true; t.tst=t.a; t.kaynasik_ek={t.a}
        if Y.bit_sina and not v.kaynasik_yuk then
          local x,y=v.a,v.b
          local bb=bir_kaydir(y,b)
          if not bb then bb=bir_kaydir(x,b); if bb then x,y=y,x end end
          if bb then f.d[y].kaynasik=true; t.tst_bit={x,bb}; t.kaynasik_ek={t.a,y} end
        end
      elseif t.op=='ve' and t.a and t.b and not t.kaynasik_yuk then
        local function eksi_bir(p,x)
          local q=f.d[p]
          return q and uygun(p,b) and ((q.op=='cikar' and q.a==x and sb(q.b)==1) or (q.op=='topla' and q.a==x and sb(q.b)==-1))
        end
        if H.bmi1 and eksi_bir(t.b,t.a) then f.d[t.b].kaynasik=true; t.blsr=t.a; t.kaynasik_ek={t.b}
        elseif H.bmi1 and eksi_bir(t.a,t.b) then f.d[t.a].kaynasik=true; t.blsr=t.b; t.kaynasik_ek={t.a}
        elseif Y.bit_sina and f.d[t.b].op=='bitnot' and uygun(t.b,b) and bir_kaydir(f.d[t.b].a,b) then
          local sid=f.d[t.b].a
          f.d[t.b].kaynasik=true; f.d[sid].kaynasik=true
          t.bitop={0x0fb3,t.a,f.d[sid].b}; t.kaynasik_ek={sid}
        elseif Y.bit_sina and f.d[t.a].op=='bitnot' and uygun(t.a,b) and bir_kaydir(f.d[t.a].a,b) then
          local sid=f.d[t.a].a
          f.d[t.a].kaynasik=true; f.d[sid].kaynasik=true
          t.bitop={0x0fb3,t.b,f.d[sid].b}; t.kaynasik_ek={sid}
        elseif H.bmi1 and f.d[t.b].op=='bitnot' and uygun(t.b,b) then
          f.d[t.b].kaynasik=true; t.andn={f.d[t.b].a,t.a}; t.kaynasik_ek={t.b}
        elseif H.bmi1 and f.d[t.a].op=='bitnot' and uygun(t.a,b) then
          f.d[t.a].kaynasik=true; t.andn={f.d[t.a].a,t.b}; t.kaynasik_ek={t.a}
        end
      elseif Y.bit_sina and (t.op=='veya' or t.op=='xor') and t.a and t.b and not t.kaynasik_yuk then
        local x,y=t.a,t.b
        local bb=bir_kaydir(y,b)
        if not bb then bb=bir_kaydir(x,b); if bb then x,y=y,x end end
        if bb then
          f.d[y].kaynasik=true
          t.bitop={(t.op=='veya') and 0x0fab or 0x0fbb,x,bb}
          t.kaynasik_ek={y}
        end
      end
    end
  end
end

function Y.arm_birlestir(f,H)
  if not H.arm_birlestir then return end
  local u=Y.kullanim(f)
  local function sb(id) local t=f.d[id]; if t and t.op=='sabit' then return t.s end end
  local function uygun(p,b)
    local t=f.d[p]
    return t and t.blok==b and u[p]==1 and not t.kaynasik and not t.ubfx and not t.ubfiz and not t.csop and not t.kaydir and not t.madd and not t.tst and not t.degil
  end
  local function kaydirma(p)

    local t=f.d[p]
    local k=t.b and sb(t.b)
    if not k then return nil end
    if t.op=='sola' and k>=1 and k<64 then return 0,k end
    if t.op=='saga' and k>=1 and k<64 then return t.isaretsiz and 1 or 2,k end
    if t.op=='carp' and k>1 and (k&(k-1))==0 then
      local n=0; while (1<<n)~=k do n=n+1 end
      return 0,n
    end
  end
  local kaydir_ok={topla=1,cikar=1,ve=1,veya=1,xor=1,kiyas=1}
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      local op=t.op
      if os.getenv('YB_B_TST')~='0' and op=='kiyas' and t.b and sb(t.b)==0 and (t.iliski=='==' or t.iliski=='!=' or not t.isaretsiz)
         and uygun(t.a,b) and f.d[t.a].op=='ve' and not f.d[t.a].ubfx and not f.d[t.a].kaydir
         and not f.d[t.a].madd and not f.d[t.a].tst and not f.d[t.a].degil then
        local v=f.d[t.a]
        v.kaynasik=true; t.tst=t.a; t.kaynasik_ek={t.a}

        if Y.bit_sina and (t.iliski=='==' or t.iliski=='!=') then
          local x,y=v.a,v.b
          local function bir_kaydir(id) local q=f.d[id]; return q and q.op=='sola' and sb(q.a)==1 and uygun(id,b) and q.b end
          local bb=bir_kaydir(y)
          if not bb then bb=bir_kaydir(x); if bb then x,y=y,x end end
          if bb then f.d[y].kaynasik=true; t.tst_bit={x,bb}; t.kaynasik_ek={t.a,y} end
        end
      elseif os.getenv('YB_B_TST')~='0' and (op=='kosul' or op=='sec') and not t.kaynasik_kiyas
         and t.a and uygun(t.a,b) and f.d[t.a].op=='ve' and not f.d[t.a].ubfx and not f.d[t.a].kaydir
         and not f.d[t.a].madd and not f.d[t.a].tst and not f.d[t.a].degil then
        local v=f.d[t.a]
        v.kaynasik=true; t.tst=t.a; t.kaynasik_ek={t.a}
        if Y.bit_sina then
          local x,y=v.a,v.b
          local function bir_kaydir(id) local q=f.d[id]; return q and q.op=='sola' and sb(q.a)==1 and uygun(id,b) and q.b end
          local bb=bir_kaydir(y)
          if not bb then bb=bir_kaydir(x); if bb then x,y=y,x end end
          if bb then f.d[y].kaynasik=true; t.tst_bit={x,bb}; t.kaynasik_ek={t.a,y} end
        end
      elseif os.getenv('YB_B_MADD')~='0' and (op=='topla' or op=='cikar') and t.a and t.b then
        local x,y=t.a,t.b
        local function carp_mi(p) local c=f.d[p]; return c.op=='carp' and uygun(p,b) and not kaydirma(p) and c.a and c.b end
        if carp_mi(y) then
          f.d[y].kaynasik=true; t.madd=y; t.kaynasik_ek={y}
        elseif op=='topla' and carp_mi(x) then
          f.d[x].kaynasik=true; t.madd=x; t.a,t.b=y,x; t.kaynasik_ek={x}
        end
      end
      if os.getenv('YB_B_KAYDIR')~='0' and not t.madd and not t.tst and kaydir_ok[op] and t.a and t.b and not sb(t.b) then
        local tip,k
        if uygun(t.b,b) then tip,k=kaydirma(t.b) end
        if tip then
          f.d[t.b].kaynasik=true; t.kaydir={t.b,tip,k}; t.kaynasik_ek={t.b}
        elseif op~='cikar' and op~='kiyas' and uygun(t.a,b) and not sb(t.a) then
          tip,k=kaydirma(t.a)
          if tip then
            f.d[t.a].kaynasik=true; t.a,t.b=t.b,t.a; t.kaydir={t.b,tip,k}; t.kaynasik_ek={t.b}
          end
        end
      end
      if (op=='ve' or op=='veya' or op=='xor') and t.a and t.b and not t.kaydir and not t.ubfx and Y.bic_ok then
        local x,y=t.a,t.b
        if f.d[y].op=='bitnot' and uygun(y,b) then
          f.d[y].kaynasik=true; t.degil=y; t.kaynasik_ek={y}
        elseif f.d[x].op=='bitnot' and uygun(x,b) then
          f.d[x].kaynasik=true; t.a,t.b=y,x; t.degil=x; t.kaynasik_ek={x}
        end
      end
      if os.getenv('YB_B_UBFX')~='0' and op=='ve' and t.b and not t.kaydir and not t.degil and uygun(t.a,b) then
        local m=sb(t.b)
        local s2=f.d[t.a]
        local k=s2.op=='saga' and s2.b and sb(s2.b)
        if m and m>0 and (m&(m+1))==0 and k and k>=0 and k<64 then
          local n=0; while (1<<n)-1~=m do n=n+1 end
          if k+n<=64 then s2.kaynasik=true; t.ubfx={t.a,k,n}; t.kaynasik_ek={t.a} end
        end
      end
      if os.getenv('YB_B_UBFIZ')~='0' and op=='sola' and t.b and not t.kaydir and not t.degil and uygun(t.a,b) then
        local k=sb(t.b)
        local s2=f.d[t.a]
        if k and k>=1 and k<64 then
          local n
          if s2.op=='ve' and s2.b then
            local m=sb(s2.b)
            if m and m>0 and (m&(m+1))==0 then
              n=0; while (1<<n)-1~=m do n=n+1 end
            end
          elseif s2.op=='genislet' and not s2.isaretli and s2.bit and s2.bit<64 then
            n=s2.bit
          end
          if n and n>=1 and k+n<=64 then s2.kaynasik=true; t.ubfiz={t.a,k,n}; t.kaynasik_ek={t.a} end
        end
      end
      if os.getenv('YB_B_CSOP')~='0' and op=='sec' and t.b and t.c and t.b~=t.c then
        local function ekle(fid,opc,xid,ters)
          f.d[fid].kaynasik=true; t.csop={opc,xid,ters}
          t.kaynasik_ek=t.kaynasik_ek or {}; t.kaynasik_ek[#t.kaynasik_ek+1]=fid
        end
        local function esles(fid,xid)
          if fid==t.a or not uygun(fid,b) then return nil end
          local q=f.d[fid]
          if q.op=='tersle' and q.a==xid then return 0xda800400
          elseif q.op=='bitnot' and q.a==xid then return 0xda800000
          elseif q.op=='topla' and ((q.a==xid and sb(q.b)==1) or (q.b==xid and sb(q.a)==1)) then return 0x9a800400 end
        end
        local opc=esles(t.b,t.c)
        if opc then ekle(t.b,opc,t.c,true)
        else
          opc=esles(t.c,t.b)
          if opc then ekle(t.c,opc,t.b,false) end
        end
      end
    end
  end
end

function Y.genel_kaynastir(f,H,E)
  if not H.genel_katlama or not E.exe then return end
  local u=Y.kullanim(f)
  if H.x64 then

    local katlanan={}
    for _,b in ipairs(f.bloklar) do
      for _,id in ipairs(b.k) do
        local t=f.d[id]
        if (t.op=='yukle' or t.op=='sakla') and not t.c and t.a then
          local g=f.d[t.a]
          local o=t.ofset or 0
          if g.op=='genel_adres' and not g.kaynasik and g.g and not g.g.text_label
             and o>=-2147483648 and o<=2147483647 and (t.op=='yukle' or t.b~=t.a) then
            t.genel=g; katlanan[t.a]=(katlanan[t.a] or 0)+1
          end
        end
      end
    end
    for id,n in pairs(katlanan) do if u[id]==n then f.d[id].kaynasik=true end end
    return
  end
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if (t.op=='yukle' or t.op=='sakla') and not t.c and t.a then
        local g=f.d[t.a]
        local w=t.bit//8
        local o=t.ofset or 0
        if g.op=='genel_adres' and u[t.a]==1 and not g.kaynasik and g.g and not g.g.text_label
           and o>=0 and o%w==0 and o<16777216 and (t.op=='yukle' or t.b~=t.a) then
          g.kaynasik=true; t.genel=g
        end
      end
    end
  end
end

Y.remat_ucuz=tonumber(os.getenv('YB_REMAT_UCUZ') or '0.3')
Y.skor_us=tonumber(os.getenv('YB_SKOR_US') or '0.5')
Y.cagri_kaydet_carpan=tonumber(os.getenv('YB_CAGRI_KAYDET') or '1')
Y.phi_komsu_tercih=os.getenv('YB_PHI_KOMSU')~='0'
Y.phi_govde=os.getenv('YB_PHI_GOVDE')~='0'
Y.bos_blok_ele=os.getenv('YB_BOS_BLOK')~='0'
Y.bos_phi_blok_ele=os.getenv('YB_BOS_PHI_BLOK')~='0'
Y.bic_ok=os.getenv('YB_BIC')~='0'
Y.bit_sina=os.getenv('YB_BIT_SINA')~='0'
Y.profil_yerlesim=os.getenv('YB_PROFIL_YERLESIM')~='0'

Y.soguk_sona_ok=os.getenv('YB_SOGUK_SONA')=='1'
Y.soguk_esik=tonumber(os.getenv('YB_SOGUK_ESIK') or '0')
Y.zincir_yerlesim=os.getenv('YB_ZINCIR_YERLESIM')~='0'
Y.profil_agirlik=os.getenv('YB_PROFIL_AGIRLIK')~='0'
Y.licm_ofset=os.getenv('YB_LICM_OFSET')~='0'

Y.statik_frekans_ok=os.getenv('YB_STATIK_FREKANS')~='0'
Y.statik_tahmin_frekans=os.getenv('YB_TAHMIN_FREKANS')~='0'
function Y.statik_frekans(f)
  local dongular=Y.dongular(f)
  local derin={}
  for _,b in ipairs(f.duz) do derin[b]=0 end
  local bas_dongu={}
  for _,dg in ipairs(dongular) do
    bas_dongu[dg.bas]=dg
    dg.boy=0
    for b in pairs(dg.govde) do derin[b]=derin[b]+1; dg.boy=dg.boy+1 end
    dg.cikis=0
  end

  local function cikis_dongusu(p,b)
    local en
    for _,dg in ipairs(dongular) do
      if dg.govde[p] and not dg.govde[b] and (not en or dg.boy>en.boy) then en=dg end
    end
    return en
  end
  for _,p in ipairs(f.duz) do
    for _,b in ipairs(p.ardil) do
      local dg=cikis_dongusu(p,b)
      if dg then dg.cikis=dg.cikis+1 end
    end
  end
  local W={}
  local rpo={}
  for _,b in ipairs(f.duz) do rpo[b.sira]=b end
  local giris=rpo[1]
  for _,b in ipairs(rpo) do
    local w=0
    if b==giris then w=1 end
    for _,p in ipairs(b.oncul) do
      if W[p] and not (bas_dongu[b] and bas_dongu[b].govde[p]) then
        local dg=cikis_dongusu(p,b)
        if dg then
          w=w+(W[dg.bas] or 0)/(dg.carpan or 1)/math.max(1,dg.cikis)
        else
          local pr=1/math.max(1,#p.ardil)
          if #p.ardil==2 and Y.dal_tahmin_ok and Y.statik_tahmin_frekans then

            pr=math.max(0.1,math.min(0.9,0.5+0.4*Y.dal_tahmin(f,p,b)))
          end
          w=w+W[p]*pr
        end
      end
    end
    local t=b.son and f.d[b.son]
    if t and t.op=='tuzak' then w=w*0.01 end
    local dg=bas_dongu[b]
    if dg then dg.carpan=(derin[b]<=4) and 8 or 1; w=w*dg.carpan end
    W[b]=math.max(w,1e-4)
  end
  return W
end

function Y.tahsis(f,H)
  local depths=f.dokum_agirlikli and Y.dongu_derinligi(f) or {}
  local weights={}
  local giris_sayi=f.profil and Y.profil_agirlik and f.profil[f.duz[1].no]
  local frek=f.dokum_agirlikli and Y.statik_frekans_ok and not (giris_sayi and giris_sayi>0) and Y.statik_frekans(f)
  for _,block in ipairs(f.duz) do
    local w=8^math.min(depths[block.no] or 0,4)
    if frek then w=frek[block] end
    if giris_sayi and giris_sayi>0 then

      local bc=f.profil[block.no] or 0
      w=(bc==0) and 0.001 or math.max(0.01,bc/giris_sayi)
    end
    for p=block.bas,block.bit do weights[p]=w end
  end
  for id,it in pairs(f.ara) do
    local cost=0
    for _,p in ipairs(it.u) do cost=cost+(weights[p] or 1) end

    local t=f.d[id]
    if Y.remat_ucuz and t and (t.op=='sabit' or (H.remat_adres and (t.op=='yuva_adres' or t.op=='genel_adres'))) then
      cost=cost*Y.remat_ucuz
    end
    it.spill_weight=math.max(1e-3,cost)
  end
  Y.gruplar(f,H)
  local bul=f.grup_bul
  local liste={}
  for id,it in pairs(f.ara) do
    local t=f.d[id]
    if t and t.blok and t.blok.sira and not Y.sonucsuz[t.op] and not t.kaynasik
       and not Y.remat(f,id) and #it.p>0 then
      it.id=id; liste[#liste+1]=it
    end
  end
  table.sort(liste,function(x,y)
    local a,b=Y.aralik_bas(x),Y.aralik_bas(y)
    if a~=b then return a<b end
    return x.id<y.id
  end)

  local function SCORE(it,pos)
    if not f.dokum_agirlikli then return Y.sonraki_kullanim(it,pos) end
    return (Y.aralik_son(it)-Y.aralik_bas(it)+1)^Y.skor_us/it.spill_weight
  end
  local kayit,dokum={},{}
  local aktif,pasif={},{}
  local phi_komsu={}
  for _,b in ipairs(f.duz) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op~='phi' then break end
      for _,gg in ipairs(t.girdi) do
        local x=gg[2]
        if x then
          phi_komsu[x]=phi_komsu[x] or {}; table.insert(phi_komsu[x],id)
          phi_komsu[id]=phi_komsu[id] or {}; table.insert(phi_komsu[id],x)
        end
      end
    end
  end
  local kullanilan_kalici={}
  local grup_kayit={}
  local dokum_istek={}
  local function yuva_ver(id)
    local t=f.d[id]
    if H.remat_adres and (t.op=='yuva_adres' or t.op=='genel_adres') then

      t.remat=true; return
    end
    dokum_istek[id]=true
  end

  local function def_agirlik(id)
    local t=f.d[id]
    if not t then return 1 end
    if t.op=='param' then return weights[0] or 1 end
    if t.op=='phi' then return (t.blok and weights[t.blok.bas]) or 1 end
    return (t.konum and weights[t.konum]) or 1
  end
  local function cagri_bedel(cur)
    local pos,son=Y.aralik_bas(cur),Y.aralik_son(cur)
    local sum_w,n_cagri=0,0
    for _,cp in ipairs(f.cagri_konumlari) do
      if cp>son then break end
      if cp>=pos and Y.kapsar(cur,cp+1) then
        sum_w=sum_w+(weights[cp] or 1); n_cagri=n_cagri+1
      end
    end
    local def_w=def_agirlik(cur.id)
    local once_mi=(n_cagri>0) and (def_w<sum_w)
    local bedel=once_mi and (def_w+sum_w) or (2*sum_w)
    return bedel,n_cagri,once_mi
  end

  for _,cur in ipairs(liste) do
    local pos=Y.aralik_bas(cur)
    local son=Y.aralik_son(cur)

    local ya={}
    for _,it in ipairs(aktif) do
      if Y.aralik_son(it)<pos then
      elseif not Y.kapsar(it,pos) then pasif[#pasif+1]=it
      else ya[#ya+1]=it end
    end
    aktif=ya
    local yp={}
    for _,it in ipairs(pasif) do
      if Y.aralik_son(it)<pos then
      elseif Y.kapsar(it,pos) then aktif[#aktif+1]=it
      else yp[#yp+1]=it end
    end
    pasif=yp

    local bos={}
    for _,r in ipairs(H.ucucu) do bos[r]=math.maxinteger end
    for _,r in ipairs(H.kalici) do bos[r]=math.maxinteger end
    for _,it in ipairs(aktif) do local r=kayit[it.id]; if r and bos[r] then bos[r]=0 end end
    for _,it in ipairs(pasif) do
      local r=kayit[it.id]
      if r and bos[r] then
        local x=Y.ilk_kesisme(it,cur)
        if x and x<bos[r] then bos[r]=x end
      end
    end
    for r,it in pairs(f.sabit_ara) do
      if bos[r] then
        local x=Y.ilk_kesisme(it,cur)
        if x and x<bos[r] then bos[r]=x end
      end
    end

    local g=bul(cur.id)
    local tercih=grup_kayit[g] or f.abi_tercih[g]
    local secilen

    if Y.phi_komsu_tercih then
      for _,p in ipairs(phi_komsu[cur.id] or {}) do
        local r=kayit[p]
        if r and bos[r] and bos[r]>son then secilen=r; break end
      end
    end
    if not secilen and Y.phi_govde and phi_komsu[cur.id] and f.d[cur.id].op=='phi' then

      local function govde_serbest(r)
        if not bos[r] or bos[r]<=son then return false end
        for _,it in ipairs(pasif) do
          if kayit[it.id]==r and Y.aralik_bas(it)<=son and Y.aralik_son(it)>=pos then return false end
        end
        return true
      end
      if tercih and govde_serbest(tercih) then secilen=tercih end
      if not secilen then
        for _,r in ipairs(H.ucucu) do if govde_serbest(r) then secilen=r; break end end
      end
      if not secilen then
        for _,r in ipairs(H.kalici) do if govde_serbest(r) then secilen=r; break end end
      end
    end
    if not secilen and tercih and bos[tercih] and bos[tercih]>son then secilen=tercih end
    if not secilen and H.x64 then

      local td=f.d[cur.id]
      local op=td and td.op
      if td and td.bitop then
        local rx=td.bitop[2] and kayit[td.bitop[2]]
        if rx and bos[rx] and bos[rx]>son then secilen=rx end
      elseif op=='topla' or op=='cikar' or op=='ve' or op=='veya' or op=='xor' or op=='carp'
         or op=='sola' or op=='saga' or op=='tersle' or op=='bitnot' or op=='genislet' or op=='bayt_ters' then
        local ra=td.a and kayit[td.a]
        if ra and bos[ra] and bos[ra]>son then secilen=ra end
        if not secilen and (op=='topla' or op=='ve' or op=='veya' or op=='xor' or op=='carp') then
          local rb=td.b and kayit[td.b]
          if rb and bos[rb] and bos[rb]>son then secilen=rb end
        end
      elseif op=='sec' then
        local rc=td.c and kayit[td.c]
        if rc and bos[rc] and bos[rc]>son then secilen=rc end
        if not secilen then
          local rb=td.b and kayit[td.b]
          if rb and bos[rb] and bos[rb]>son then secilen=rb end
        end
      end
    end
    if not secilen then
      for _,r in ipairs(H.ucucu) do if bos[r]>son then secilen=r; break end end
    end
    if not secilen then
      for _,r in ipairs(H.kalici) do if bos[r]>son then secilen=r; break end end
    end
    if secilen then
      kayit[cur.id]=secilen
      cur.cagri_kaydet=nil
      if H.kalici_kume[secilen] then kullanilan_kalici[secilen]=true end
      if not grup_kayit[g] then grup_kayit[g]=secilen end
      aktif[#aktif+1]=cur
    else

      local function serbest_mi(kurb,r)
        local serbest=math.maxinteger
        for _,o in ipairs(aktif) do
          if o~=kurb and kayit[o.id]==r then serbest=0 end
        end
        if serbest==0 then return false end
        for _,o in ipairs(pasif) do
          if kayit[o.id]==r then
            local x=Y.ilk_kesisme(o,cur)
            if x and x<serbest then serbest=x end
          end
        end
        local sab=f.sabit_ara[r]
        if sab then
          local x=Y.ilk_kesisme(sab,cur)
          if x and x<serbest then serbest=x end
        end
        return serbest>son
      end
      local kurban,kurban_k=nil,-1
      for _,it in ipairs(aktif) do
        local r=kayit[it.id]
        if r and bos[r]~=nil then
          local k=SCORE(it,pos)
          if k>kurban_k and Y.ilk_kesisme(it,cur) and serbest_mi(it,r) then kurban=it; kurban_k=k end
        end
      end
      local kendi=SCORE(cur,pos)
      local kurban_ok=(kurban~=nil and kurban_k>kendi)
      local kurban_remat=false
      if kurban_ok then
        local kt=f.d[kurban.id]
        kurban_remat=kt and (kt.op=='sabit' or (H.remat_adres and (kt.op=='yuva_adres' or kt.op=='genel_adres')))
      end
      local ck_secilen,ck_bedel
      if H.cagri_kaydet and not kurban_remat then
        local bedel,n_cagri=cagri_bedel(cur)
        local carpan=H.cagri_kaydet_carpan or Y.cagri_kaydet_carpan
        local max_c=H.cagri_kaydet_max
        local c_ok=(not max_c) or (n_cagri<=max_c) or (bedel<=0.05 and n_cagri<=max_c+1)
        if c_ok and bedel*carpan<cur.spill_weight and (not kurban_ok or bedel<=kurban.spill_weight) then
          local bos2={}
          for _,r in ipairs(H.ucucu) do bos2[r]=math.maxinteger end
          for _,it in ipairs(aktif) do local r=kayit[it.id]; if r and bos2[r] then bos2[r]=0 end end
          for _,it in ipairs(pasif) do
            local r=kayit[it.id]
            if r and bos2[r] then
              local x=Y.ilk_kesisme(it,cur)
              if x and x<bos2[r] then bos2[r]=x end
            end
          end
          for r,it in pairs(f.sabit_ara_cagrisiz) do
            if bos2[r] then
              local x=Y.ilk_kesisme(it,cur)
              if x and x<bos2[r] then bos2[r]=x end
            end
          end
          if tercih and bos2[tercih] and bos2[tercih]>son then ck_secilen=tercih end
          if not ck_secilen then
            for i=#H.ucucu,1,-1 do local r=H.ucucu[i]; if bos2[r]>son then ck_secilen=r; break end end
          end
          ck_bedel=bedel
        end
      end
      if ck_secilen then
        kayit[cur.id]=ck_secilen
        cur.cagri_kaydet=true
        if not grup_kayit[g] then grup_kayit[g]=ck_secilen end
        aktif[#aktif+1]=cur
      elseif kurban_ok then
        local r=kayit[kurban.id]
        if os.getenv('YB_TAHSIS_IZ')==f.ad then io.stderr:write(string.format('DOKUM? cur=%%%d(%s) kendi=%.3f kurban=%%%d(%s) k=%.3f uygun=true\n',cur.id,f.d[cur.id].op,kendi,kurban.id,f.d[kurban.id].op,kurban_k)) end
        kayit[cur.id]=r; kayit[kurban.id]=nil; kurban.cagri_kaydet=nil
        if f.d[kurban.id].op=='sabit' then f.d[kurban.id].kayitli=nil
        else yuva_ver(kurban.id) end
        local ya2={}
        for _,it in ipairs(aktif) do if it~=kurban then ya2[#ya2+1]=it end end
        ya2[#ya2+1]=cur; aktif=ya2
        if H.kalici_kume[r] then kullanilan_kalici[r]=true end
      else
        if os.getenv('YB_TAHSIS_IZ')==f.ad then io.stderr:write(string.format('DOKUM? cur=%%%d(%s) kendi=%.3f kurban=%s k=%.3f uygun=%s\n',cur.id,f.d[cur.id].op,kendi,kurban and ('%'..kurban.id..'('..f.d[kurban.id].op..')') or '-',kurban_k,tostring(kurban~=nil))) end
        if f.d[cur.id].op=='sabit' then f.d[cur.id].kayitli=nil
        else yuva_ver(cur.id) end
      end
    end
  end

  if next(dokum_istek) and os.getenv('YB_IKINCI_SANS')~='0' then
    local per={}
    for _,r in ipairs(H.ucucu) do per[r]={} end
    for _,r in ipairs(H.kalici) do per[r]={} end
    local kurtar={}
    for _,it in ipairs(liste) do
      local r=kayit[it.id]
      if r and per[r] then per[r][#per[r]+1]=it
      elseif dokum_istek[it.id] then kurtar[#kurtar+1]=it end
    end
    table.sort(kurtar,function(a,b)
      if a.spill_weight~=b.spill_weight then return a.spill_weight>b.spill_weight end
      return a.id<b.id
    end)
    local function reg_serbest(it,r,sab)
      if sab and Y.ilk_kesisme(sab,it) then return false end
      for _,o in ipairs(per[r]) do
        if Y.ilk_kesisme(o,it) then return false end
      end
      return true
    end
    local takas_say=0
    local takas_ok=os.getenv('YB_IKINCI_TAKAS')~='0'
    local function bos_ara(it)
      local secilen,ck
      local g=bul(it.id)
      local tercih=grup_kayit[g] or f.abi_tercih[g]
      local function dene(r)
        if not r or not per[r] then return false end
        if H.kalici_kume[r] and not kullanilan_kalici[r] and it.spill_weight<=2 then return false end
        if reg_serbest(it,r,f.sabit_ara[r]) then secilen=r; return true end
      end
      if Y.phi_komsu_tercih then
        for _,p in ipairs(phi_komsu[it.id] or {}) do if dene(kayit[p]) then break end end
      end
      if not secilen then dene(tercih) end
      if not secilen then
        for _,r in ipairs(H.ucucu) do if reg_serbest(it,r,f.sabit_ara[r]) then secilen=r; break end end
      end
      if not secilen then
        for _,r in ipairs(H.kalici) do
          if kullanilan_kalici[r] and reg_serbest(it,r,f.sabit_ara[r]) then secilen=r; break end
        end
      end
      if not secilen and it.spill_weight>2 then
        for _,r in ipairs(H.kalici) do
          if not kullanilan_kalici[r] and reg_serbest(it,r,f.sabit_ara[r]) then secilen=r; break end
        end
      end
      if not secilen and H.cagri_kaydet then
        local bedel,n_cagri=cagri_bedel(it)
        local carpan=H.cagri_kaydet_carpan or Y.cagri_kaydet_carpan
        local max_c=H.cagri_kaydet_max
        local c_ok=(not max_c) or (n_cagri<=max_c) or (bedel<=0.05 and n_cagri<=max_c+1)
        if c_ok and bedel*carpan<it.spill_weight then
          if tercih and per[tercih] and not H.kalici_kume[tercih]
             and reg_serbest(it,tercih,f.sabit_ara_cagrisiz[tercih]) then
            secilen=tercih; ck=true
          end
          if not secilen then
            for i=#H.ucucu,1,-1 do
              local r=H.ucucu[i]
              if reg_serbest(it,r,f.sabit_ara_cagrisiz[r]) then secilen=r; ck=true; break end
            end
          end
        end
      end
      return secilen,ck,g,tercih
    end
    local function remat_ucuz_mi(o)
      local td=f.d[o.id]
      return td and (td.op=='sabit' or (H.remat_adres and (td.op=='yuva_adres' or td.op=='genel_adres')))
    end

    local function dene_takas(it,r,sab)
      if not r or not per[r] then return nil end
      if H.kalici_kume[r] and not kullanilan_kalici[r] and it.spill_weight<=2 then return nil end
      if sab and Y.ilk_kesisme(sab,it) then return nil end
      local cakis={}
      for _,o in ipairs(per[r]) do
        if Y.ilk_kesisme(o,it) then
          cakis[#cakis+1]=o
          if #cakis>12 then return nil end
        end
      end
      if #cakis==0 then return nil end
      local plan,ek={},{}
      local remat_maliyet=0
      local function r2_uygun(o,r2,sab2)
        if r2==r or not per[r2] then return false end
        if not reg_serbest(o,r2,sab2) then return false end
        local e=ek[r2]
        if e then
          for _,x in ipairs(e) do if Y.ilk_kesisme(x,o) then return false end end
        end
        return true
      end
      for _,o in ipairs(cakis) do
        local hedef,hck
        for _,r2 in ipairs(H.ucucu) do
          if r2_uygun(o,r2,f.sabit_ara[r2]) then hedef=r2; break end
        end
        if not hedef then
          for _,r2 in ipairs(H.kalici) do
            if kullanilan_kalici[r2] and r2_uygun(o,r2,f.sabit_ara[r2]) then hedef=r2; break end
          end
        end
        if not hedef and o.cagri_kaydet then
          for i=#H.ucucu,1,-1 do
            local r2=H.ucucu[i]
            if r2_uygun(o,r2,f.sabit_ara_cagrisiz[r2]) then hedef=r2; hck=true; break end
          end
        end
        if not hedef and o.spill_weight>2 then
          for _,r2 in ipairs(H.kalici) do
            if not kullanilan_kalici[r2] and r2_uygun(o,r2,f.sabit_ara[r2]) then hedef=r2; break end
          end
        end
        if hedef then
          ek[hedef]=ek[hedef] or {}; ek[hedef][#ek[hedef]+1]=o
          plan[#plan+1]={o,hedef,hck}
        elseif remat_ucuz_mi(o) and (remat_maliyet+o.spill_weight)*2<it.spill_weight then
          remat_maliyet=remat_maliyet+o.spill_weight
          plan[#plan+1]={o,nil,nil}
        else
          return nil
        end
      end
      return plan
    end
    local function uygula_takas(r,plan)
      local cset={}
      for _,pl in ipairs(plan) do cset[pl[1]]=true end
      local np={}
      for _,o in ipairs(per[r]) do if not cset[o] then np[#np+1]=o end end
      per[r]=np
      for _,pl in ipairs(plan) do
        local o,r2,hck=pl[1],pl[2],pl[3]
        if r2 then
          kayit[o.id]=r2; o.cagri_kaydet=hck
          per[r2][#per[r2]+1]=o
          if H.kalici_kume[r2] then kullanilan_kalici[r2]=true end
        else
          kayit[o.id]=nil; o.cagri_kaydet=nil
          if f.d[o.id].op=='sabit' then f.d[o.id].kayitli=nil
          else yuva_ver(o.id) end
        end
      end
      takas_say=takas_say+1
    end
    for _,it in ipairs(kurtar) do
      local secilen,ck,g,tercih=bos_ara(it)
      if not secilen and takas_ok and takas_say<256 then
        local function ara_takas(r,sab)
          local pl=dene_takas(it,r,sab)
          if pl then uygula_takas(r,pl); secilen=r; return true end
        end
        if Y.phi_komsu_tercih then
          for _,p in ipairs(phi_komsu[it.id] or {}) do
            local r=kayit[p]
            if r and ara_takas(r,f.sabit_ara[r]) then break end
          end
        end
        if not secilen and tercih then ara_takas(tercih,f.sabit_ara[tercih]) end
        if not secilen then
          for _,r in ipairs(H.kalici) do
            if kullanilan_kalici[r] and ara_takas(r,f.sabit_ara[r]) then break end
          end
        end
        if not secilen then
          for _,r in ipairs(H.ucucu) do if ara_takas(r,f.sabit_ara[r]) then break end end
        end
        if not secilen and it.spill_weight>2 then
          for _,r in ipairs(H.kalici) do
            if not kullanilan_kalici[r] and ara_takas(r,f.sabit_ara[r]) then break end
          end
        end
        if not secilen and H.cagri_kaydet then
          local bedel,n_cagri=cagri_bedel(it)
          local carpan=H.cagri_kaydet_carpan or Y.cagri_kaydet_carpan
          local max_c=H.cagri_kaydet_max
          local c_ok=(not max_c) or (n_cagri<=max_c) or (bedel<=0.05 and n_cagri<=max_c+1)
          if c_ok and bedel*carpan<it.spill_weight then
            if tercih and not H.kalici_kume[tercih] and ara_takas(tercih,f.sabit_ara_cagrisiz[tercih]) then
              ck=true
            end
            if not secilen then
              for i=#H.ucucu,1,-1 do
                local r=H.ucucu[i]
                if ara_takas(r,f.sabit_ara_cagrisiz[r]) then ck=true; break end
              end
            end
          end
        end
      end
      if secilen then
        kayit[it.id]=secilen; it.cagri_kaydet=ck
        dokum_istek[it.id]=nil
        per[secilen][#per[secilen]+1]=it
        if H.kalici_kume[secilen] then kullanilan_kalici[secilen]=true end
        if not grup_kayit[g] then grup_kayit[g]=secilen end
      end
    end
  end

  local function aralik_kapsar(a,b)
    local pa,pb=a and a.p,b and b.p
    if not pa or not pb or #pa==0 or #pb==0 then return false end
    local i=1
    for j=1,#pb,2 do
      local b1,b2=pb[j],pb[j+1]
      while i<=#pa and pa[i+1]<b1 do i=i+2 end
      if i>#pa or pa[i]>b1 or pa[i+1]<b2 then return false end
    end
    return true
  end
  if H.remat_adres and next(dokum_istek) then
    local remat_par=os.getenv('YB_REMAT_PARALEL')~='0'
    local paralel_kul={}
    if not remat_par then
      for _,b in ipairs(f.duz) do
        for _,id in ipairs(b.k) do
          local t=f.d[id]
          if t.op=='phi' then
            for _,gg in ipairs(t.girdi) do if gg[2] then paralel_kul[gg[2]]=true end end
          elseif t.op=='cagri' or t.op=='ic' then
            if t.args then for _,x in ipairs(t.args) do paralel_kul[x]=true end end
            if t.dolayli then paralel_kul[t.dolayli]=true end
          end
        end
      end
    end
    local arm_remat2=os.getenv('YB_REMAT_ARM2')=='1'
    local x64_carp_ok={[2]=true,[3]=true,[4]=true,[5]=true,[8]=true,[9]=true}
    local function sb(x) local c=x and f.d[x]; if c and c.op=='sabit' then return c.s end end
    for id in pairs(dokum_istek) do
      if not paralel_kul[id] then
        local t=f.d[id]
        local base,imm
        if t and t.op=='topla' then
          local sa,sb2=sb(t.a),sb(t.b)
          if sb2 and kayit[t.a] then base,imm=t.a,sb2
          elseif sa and kayit[t.b] then base,imm=t.b,sa end
          local ok_imm
          if imm then
            if H.x64 then ok_imm=(imm>=-2147483648 and imm<=2147483647)
            elseif arm_remat2 then ok_imm=(imm>-16777216 and imm<16777216)
            else ok_imm=(imm>-4096 and imm<4096) or (imm>-16777216 and imm<16777216 and imm%4096==0) end
          end
          if not ok_imm then base=nil end
        elseif t and t.op=='sola' then
          local k=sb(t.b)
          if k and kayit[t.a] and ((H.x64 and k>=1 and k<=3) or (not H.x64 and k>=1 and k<64)) then
            base,imm=t.a,k
          end
        elseif t and t.op=='carp' then
          local sa,sb2=sb(t.a),sb(t.b)
          local b0,k
          if sb2 and kayit[t.a] then b0,k=t.a,sb2
          elseif sa and kayit[t.b] then b0,k=t.b,sa end
          if b0 and k then
            if H.x64 and x64_carp_ok[k] then base,imm=b0,k
            elseif not H.x64 and k>=2 and (((k&(k-1))==0 and k<=4611686018427387904) or (k>2 and ((k-1)&(k-2))==0 and k-1<=4611686018427387904)) then
              base,imm=b0,k
            end
          end
        end
        if base and f.ara[base] and not f.ara[base].cagri_kaydet and aralik_kapsar(f.ara[base],f.ara[id]) then
          t.remat=true; t.remat_reg=kayit[base]; t.remat_imm=imm
          dokum_istek[id]=nil
        end
      end
    end
  end

  local function aralik_birles(pa,pb)
    local r={}
    local i,j,na,nb=1,1,#pa,#pb
    local function ek(lo,hi)
      local n=#r
      if n>0 and lo<=r[n]+1 then if hi>r[n] then r[n]=hi end
      else r[n+1]=lo; r[n+2]=hi end
    end
    while i<=na and j<=nb do
      if pa[i]<=pb[j] then ek(pa[i],pa[i+1]); i=i+2
      else ek(pb[j],pb[j+1]); j=j+2 end
    end
    while i<=na do ek(pa[i],pa[i+1]); i=i+2 end
    while j<=nb do ek(pb[j],pb[j+1]); j=j+2 end
    return r
  end
  local function dokum_araligi(id,dokum_mi,haric_girdi)
    local p=f.ara[id].p
    local t=f.d[id]
    if dokum_mi and t then
      if t.op=='phi' and t.girdi and #t.girdi>0 then
        local pts={}
        for _,gg in ipairs(t.girdi) do
          if gg[1] and gg[1].bit and (not haric_girdi or gg[2]~=haric_girdi) then pts[#pts+1]=gg[1].bit end
        end
        if #pts>0 then
          table.sort(pts)
          local pb={}
          for _,pt in ipairs(pts) do pb[#pb+1]=pt; pb[#pb+1]=pt end
          p=aralik_birles(p,pb)
        end
      elseif t.op=='param' and #p>0 then
        p=aralik_birles(p,{0,p[1]})
      end
    end
    return {p=p}
  end
  local function yuva_uyumlu(id1,da1,tur1,id2,da2,tur2)
    if not Y.ilk_kesisme(da1,da2) then return true end
    if tur1~='dokum' or tur2~='dokum' then return false end
    local t1,t2=f.d[id1],f.d[id2]
    if t1 and t1.op=='phi' and t1.girdi then
      local es=false
      for _,gg in ipairs(t1.girdi) do if gg[2]==id2 then es=true; break end end
      if es and not Y.ilk_kesisme(dokum_araligi(id1,true,id2),da2) then return true end
    end
    if t2 and t2.op=='phi' and t2.girdi then
      local es=false
      for _,gg in ipairs(t2.girdi) do if gg[2]==id1 then es=true; break end end
      if es and not Y.ilk_kesisme(da1,dokum_araligi(id2,true,id1)) then return true end
    end
    return false
  end
  local tanim_sakla_ok=os.getenv('YB_TANIM_SAKLA')~='0'
  local istekler={}
  for _,it in ipairs(liste) do
    if dokum_istek[it.id] then
      istekler[#istekler+1]={id=it.id,tur='dokum',w=it.spill_weight}
    elseif H.cagri_kaydet and kayit[it.id] and it.cagri_kaydet then
      local cpler,sum_w={},0
      for _,cp in ipairs(f.cagri_konumlari) do
        if cp>Y.aralik_son(it) then break end
        if Y.kapsar(it,cp+1) then cpler[#cpler+1]=cp; sum_w=sum_w+(weights[cp] or 1) end
      end
      if #cpler>0 then
        local once_mi=tanim_sakla_ok and (def_agirlik(it.id)<sum_w)
        istekler[#istekler+1]={id=it.id,tur='cagri',r=kayit[it.id],cpler=cpler,w=it.spill_weight,once=once_mi}
      end
    end
  end
  table.sort(istekler,function(a,b)
    if a.w~=b.w then return a.w>b.w end
    return a.id<b.id
  end)
  local konum_blok={}
  for _,b in ipairs(f.duz) do
    for _,id in ipairs(b.k) do konum_blok[f.d[id].konum]=b end
  end
  local dokum_havuz={}
  local dokum_slot={}
  local dokum_boy=0
  f.cagri_kaydet={}
  f.tanimda_sakla={}
  for _,req in ipairs(istekler) do
    local da=dokum_araligi(req.id,req.tur=='dokum' or req.once)
    local sec_slot

    if req.tur=='dokum' and phi_komsu[req.id] then
      for _,nb in ipairs(phi_komsu[req.id]) do
        local sl=dokum_slot[nb]
        if sl then
          local ok=true
          for _,u in ipairs(sl.uyeler) do
            if not yuva_uyumlu(req.id,da,'dokum',u[1],u[2],u[3]) then ok=false; break end
          end
          if ok then sec_slot=sl; break end
        end
      end
    end
    if not sec_slot then
      for _,sl in ipairs(dokum_havuz) do
        if not Y.ilk_kesisme(sl.ara,da) then sec_slot=sl; break end
      end
    end
    local ofs
    if sec_slot then
      sec_slot.ara={p=aralik_birles(sec_slot.ara.p,da.p)}
      sec_slot.uyeler[#sec_slot.uyeler+1]={req.id,da,req.tur}
      ofs=sec_slot.ofset
    else
      ofs=dokum_boy; dokum_boy=dokum_boy+8
      sec_slot={ofset=ofs,ara={p=aralik_birles(da.p,{})},uyeler={{req.id,da,req.tur}}}
      dokum_havuz[#dokum_havuz+1]=sec_slot
    end
    if req.tur=='dokum' then
      dokum[req.id]=ofs; dokum_slot[req.id]=sec_slot
    else
      if req.once then f.tanimda_sakla[req.id]=ofs end
      local it=f.ara[req.id]
      local cpler=req.cpler
      for idx=1,#cpler do
        local cp=cpler[idx]
        local prev_cp=cpler[idx-1]
        local next_cp=cpler[idx+1]
        local skip_save_prev=(prev_cp~=nil and konum_blok[prev_cp]==konum_blok[cp]
                              and Y.sonraki_kullanim(it,prev_cp+1)>cp)
        local skip_restore=(next_cp~=nil and konum_blok[cp]==konum_blok[next_cp]
                            and Y.sonraki_kullanim(it,cp+1)>next_cp)
        local kaydet_mi=(not req.once) and (not skip_save_prev)
        local yukle_mi=not skip_restore
        if kaydet_mi or yukle_mi then
          local L=f.cagri_kaydet[cp] or {}; f.cagri_kaydet[cp]=L
          L[#L+1]={req.r,ofs,req.id,kaydet_mi,yukle_mi}
        end
      end
    end
  end
  for _,L in pairs(f.cagri_kaydet) do
    table.sort(L,function(a,b) return a[2]<b[2] end)
  end
  if dokum_boy>0 then
    local kaydir=(dokum_boy+15)//16*16
    for id=1,f.n do
      local t=f.d[id]
      if t then
        if t.op=='yuva_adres' then t.ofset=t.ofset+kaydir
        elseif t.op=='ic' and t.yuvalar then
          for i=1,#t.yuvalar do t.yuvalar[i]=t.yuvalar[i]+kaydir end
        end
      end
    end
    f.yuva=f.yuva+kaydir
  end

  if E_DENETLE then
    local per={}
    for _,it in ipairs(liste) do
      local r=kayit[it.id]
      if r then per[r]=per[r] or {}; table.insert(per[r],it) end
    end
    for r,l in pairs(per) do
      for i=1,#l do for j=i+1,#l do
        local x=Y.ilk_kesisme(l[i],l[j])
        if x then
          error(string.format('YB TAHSIS HATASI %s: kayit %d, %%%d ile %%%d konum %d',
            f.ad,r,l[i].id,l[j].id,x),0)
        end
      end end
      local sab=f.sabit_ara[r]
      if sab then
        for i=1,#l do
          local x=Y.ilk_kesisme(l[i],l[i].cagri_kaydet and (f.sabit_ara_cagrisiz[r] or Y.ara_yeni()) or sab)
          if x then
            error(string.format('YB TAHSIS HATASI %s: kayit %d sabit aralikla cakisti (%%%d, konum %d)',
              f.ad,r,l[i].id,x),0)
          end
        end
      end
    end
    for _,sl in ipairs(dokum_havuz) do
      local u=sl.uyeler
      for i=1,#u do for j=i+1,#u do
        if not yuva_uyumlu(u[i][1],u[i][2],u[i][3],u[j][1],u[j][2],u[j][3]) then
          local x=Y.ilk_kesisme(u[i][2],u[j][2]) or -1
          error(string.format('YB DOKUM HATASI %s: yuva %d, %%%d ile %%%d konum %d',
            f.ad,sl.ofset,u[i][1],u[j][1],x),0)
        end
      end end
    end
  end

  if os.getenv('YB_TAHSIS_IZ')==f.ad then
    for _,it in ipairs(liste) do
      local t=f.d[it.id]
      io.stderr:write(table.concat(it.p,',')..' ') io.stderr:write(string.format('%%%d %s bas=%d son=%d w=%.1f kayit=%s dokum=%s cagri=%s remat=%s\n',it.id,t.op..(t.op=='param' and tostring(t.sira) or '')..(t.op=='sabit' and tostring(t.s) or ''),Y.aralik_bas(it),Y.aralik_son(it),it.spill_weight,tostring(kayit[it.id]),tostring(dokum[it.id]),tostring(it.cagri_kaydet),tostring(t.remat or (t.op=='sabit' and not t.kayitli))))
    end
  end
  f.kayit=kayit; f.dokum=dokum
  local kl={}
  for r in pairs(kullanilan_kalici) do kl[#kl+1]=r end
  table.sort(kl)
  f.kalici_kayitlar=kl
  return f
end

local A={}
Y.ARM=A

A.kosul={['==']=0,['!=']=1,['<']=11,['>=']=10,['>']=12,['<=']=13}
A.kosul_u={['==']=0,['!=']=1,['<']=3,['>=']=2,['>']=8,['<=']=9}
A.ters={[0]=1,[1]=0,[2]=3,[3]=2,[4]=5,[5]=4,[6]=7,[7]=6,[8]=9,[9]=8,[10]=11,[11]=10,[12]=13,[13]=12}
A.ikili={topla=0x8b000000,cikar=0xcb000000,carp=0x9b007c00,
         ve=0x8a000000,veya=0xaa000000,xor=0xca000000,
         sola=0x9ac02000,saga=0x9ac02400}
A.mantik_anlik={ve=0x92000000,veya=0xb2000000,xor=0xd2000000}
A.yukle_imm={[8]=0x39400000,[16]=0x79400000,[32]=0xb9400000,[64]=0xf9400000}
A.yukle_imm_s={[8]=0x39800000,[16]=0x79800000,[32]=0xb9800000,[64]=0xf9400000}
A.sakla_imm={[8]=0x39000000,[16]=0x79000000,[32]=0xb9000000,[64]=0xf9000000}
A.yukle_reg={[8]=0x38606800,[16]=0x78607800,[32]=0xb8607800,[64]=0xf8607800}
A.yukle_reg_s={[8]=0x38a06800,[16]=0x78a07800,[32]=0xb8a07800,[64]=0xf8607800}
A.sakla_reg={[8]=0x38206800,[16]=0x78207800,[32]=0xb8207800,[64]=0xf8207800}

Y.dongu_dondur=os.getenv('YB_DONDUR')~='0'
Y.carp_ayir=os.getenv('YB_CARP_AYIR')~='0'
Y.cbz_ok=os.getenv('YB_CBZ')~='0'
Y.islev_hiza=tonumber(os.getenv('YB_ISLEV_HIZA') or '0')
Y.l1_32=os.getenv('YB_L1_32')~='0'
Y.cekirdek_hiza=tonumber(os.getenv('YB_CEKIRDEK_HIZA') or '64')
function A.yeni(f,E,H)
  local M={f=f,E=E,H=H}
  local u32_raw,hex=E.u32,E.hex
  local kazi_kume={[H.kazi[1]]=true,[H.kazi[2]]=true,[H.kazi[3]]=true}
  M.kazi_ofset={}; M.kazi_konum=-1
  local function kazi_kontrol()
    if M.kazi_konum~=E.kod_boy() or Y.son_isaret_konum==E.kod_boy() then M.kazi_ofset={} end
  end
  local function u32(w)
    kazi_kontrol()
    local rd=w&31
    if M.kazi_ofset[rd] then
      local is_st=((w&0x3fc00000)==0x39000000) or ((w&0x3fe00c00)==0x38200800)
               or ((w&0x3fc00000)==0x29000000) or ((w&0xffc00000)==0xf9800000)
      if not is_st then M.kazi_ofset[rd]=nil end
    end
    local rt2=(w>>10)&31
    if M.kazi_ofset[rt2] and ((w&0x3fc00000)==0x29400000) then M.kazi_ofset[rt2]=nil end
    u32_raw(w)
    M.kazi_konum=E.kod_boy()
  end

  function M.kazi(i) return H.kazi[i] end

  function M.sabit_kayit(v,r) E.immediate(v,r); return r end

  function M.sabit_mi(id)
    local t=f.d[id]
    if t and t.op=='sabit' then return t.s end
  end

  function M.oku(id,kazi_no)
    local r=f.kayit[id]
    if r then return r end
    local k=H.kazi[kazi_no or 1]
    local s=M.sabit_mi(id)
    if s then E.immediate(s,k); return k end
    local d=f.dokum[id]
    if d then M.yuva_yukle(k,M.yuva_ofset(d)); return k end
    if f.d[id].remat then M.remat_uret(f.d[id],k); return k end

    E.immediate(0,k); return k
  end

  function M.yuva_ofset(o) return f.yuva_taban+o end
  function M.remat_uret(t,d)
    if t.op=='yuva_adres' then
      local o=M.yuva_ofset(t.ofset)
      if o<4096 then u32(0x910003a0|(o<<10)|d)
      else u32(0x914003a0|((o//4096)<<10)|d)
        if o%4096~=0 then u32(0x91000000|((o%4096)<<10)|(d<<5)|d) end end
    elseif t.op=='topla' then
      local v,rn=t.remat_imm,t.remat_reg
      if v>=0 and v<4096 then u32(0x91000000|(v<<10)|(rn<<5)|d)
      elseif v<0 and v>-4096 then u32(0xd1000000|((-v)<<10)|(rn<<5)|d)
      elseif v>=4096 and v<16777216 then
        u32(0x91400000|((v>>12)<<10)|(rn<<5)|d)
        if (v&4095)~=0 then u32(0x91000000|((v&4095)<<10)|(d<<5)|d) end
      else
        local w=-v
        u32(0xd1400000|((w>>12)<<10)|(rn<<5)|d)
        if (w&4095)~=0 then u32(0xd1000000|((w&4095)<<10)|(d<<5)|d) end
      end
    elseif t.op=='sola' then
      local k,rn=t.remat_imm,t.remat_reg
      u32(0xd3400000|(((64-k)%64)<<16)|((63-k)<<10)|(rn<<5)|d)
    elseif t.op=='carp' then
      local sv,rn=t.remat_imm,t.remat_reg
      if (sv&(sv-1))==0 then
        local k=0; while (1<<k)~=sv do k=k+1 end
        u32(0xd3400000|(((64-k)%64)<<16)|((63-k)<<10)|(rn<<5)|d)
      else
        local k=0; while (1<<k)~=(sv-1) do k=k+1 end
        u32(0x8b000000|(rn<<16)|(k<<10)|(rn<<5)|d)
      end
    else
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),t.g}
      u32(0x90000000|d); u32(0x91000000|(d<<5)|d)
    end
  end

  function M.oku_z(id,kazi_no)
    if not f.kayit[id] and M.sabit_mi(id)==0 then return 31 end
    return M.oku(id,kazi_no)
  end

  function M.oku_hedef(id,d)
    local r=f.kayit[id]
    if r then M.tasi(d,r); return end
    local s=M.sabit_mi(id)
    if s then E.immediate(s,d); return end
    local dk=f.dokum[id]
    if dk then M.yuva_yukle(d,M.yuva_ofset(dk)); return end
    if f.d[id] and f.d[id].remat then M.remat_uret(f.d[id],d); return end
    E.immediate(0,d)
  end

  function M.yuva_yukle(r,ofset)
    local y=M.son_yuk
    if y and y.ofset==ofset and y.konum==E.kod_boy() and Y.son_isaret_konum~=E.kod_boy() then
      if y.r==r then return end
      M.tasi(r,y.r); M.son_yuk={r=r,ofset=ofset,konum=E.kod_boy()}
      if kazi_kume[r] then M.kazi_ofset[r]=ofset; M.kazi_konum=E.kod_boy() end
      return
    end
    kazi_kontrol()
    if kazi_kume[r] and M.kazi_ofset[r]==ofset then return end
    for _,k in ipairs(H.kazi) do
      if M.kazi_ofset[k]==ofset then
        M.tasi(r,k); M.son_yuk={r=r,ofset=ofset,konum=E.kod_boy()}
        if kazi_kume[r] then M.kazi_ofset[r]=ofset; M.kazi_konum=E.kod_boy() end
        return
      end
    end
    if Y.sayac then Y.sayac.dokum=Y.sayac.dokum or {}; Y.sayac.dokum[#Y.sayac.dokum+1]=E.kod_boy() end
    if ofset//8<4096 then u32(0xf9400000|((ofset//8)<<10)|(29<<5)|r)
    else E.immediate(ofset,H.kazi[3]); u32(0xf8606800|(H.kazi[3]<<16)|(29<<5)|r) end
    M.son_yuk={r=r,ofset=ofset,konum=E.kod_boy()}
    if kazi_kume[r] then M.kazi_ofset[r]=ofset; M.kazi_konum=E.kod_boy() end
  end
  function M.yuva_sakla(r,ofset)
    kazi_kontrol()
    for _,k in ipairs(H.kazi) do if M.kazi_ofset[k]==ofset then M.kazi_ofset[k]=nil end end
    if M.kayitli_yuva then M.kayitli_yuva[ofset]=nil end
    if Y.sayac then Y.sayac.dokum=Y.sayac.dokum or {}; Y.sayac.dokum[#Y.sayac.dokum+1]=-E.kod_boy() end
    if ofset//8<4096 then u32(0xf9000000|((ofset//8)<<10)|(29<<5)|r)
    else E.immediate(ofset,H.kazi[3]); u32(0xf8206800|(H.kazi[3]<<16)|(29<<5)|r) end
    if ofset//8<4096 or r~=H.kazi[3] then
      M.son_yuk={r=r,ofset=ofset,konum=E.kod_boy()}
      if kazi_kume[r] then M.kazi_ofset[r]=ofset; M.kazi_konum=E.kod_boy() end
    else M.son_yuk=nil end
  end
  function M.yuva_sakla_toplu(yaz)
    table.sort(yaz,function(a,b) return a[2]<b[2] end)
    local i=1
    while i<=#yaz do
      local a,b=yaz[i],yaz[i+1]
      local oa=M.yuva_ofset(a[2])
      if b and b[2]==a[2]+8 and oa>=0 and oa<=504 and oa%8==0 then
        kazi_kontrol()
        for _,k in ipairs(H.kazi) do if M.kazi_ofset[k]==oa or M.kazi_ofset[k]==oa+8 then M.kazi_ofset[k]=nil end end
        if Y.sayac then Y.sayac.dokum=Y.sayac.dokum or {}; Y.sayac.dokum[#Y.sayac.dokum+1]=-E.kod_boy() end
        u32(0xa9000000|((oa//8)<<15)|(b[1]<<10)|(29<<5)|a[1])
        if M.kayitli_yuva then
          M.kayitli_yuva[oa]=a[3]; M.kayitli_yuva[oa+8]=b[3]
        end
        i=i+2
      else
        M.yuva_sakla(a[1],oa)
        if M.kayitli_yuva and a[3] then M.kayitli_yuva[oa]=a[3] end
        i=i+1
      end
    end
  end

  function M.hedef(id)
    local r=f.kayit[id]
    if r then return r end
    return H.kazi[1]
  end
  function M.hedef_bitir(id,r)
    local d=f.dokum[id] or (f.tanimda_sakla and f.tanimda_sakla[id])
    if d then M.yuva_sakla(r,M.yuva_ofset(d)) end
  end

  function M.tasi(d,s) if d~=s then u32(0xaa0003e0|(s<<16)|d) end end

  function M.anlik12(v) if v>=0 and v<4096 then return v end end

  function M.carp_ayrisim(c)
    if not c or c<3 then return nil end
    local a=0
    while c%2==0 do c=c//2; a=a+1 end
    local m=c-1
    if m>0 and (m&(m-1))==0 then
      local b=0; while (1<<b)~=m do b=b+1 end
      if b>=1 and b<64 and a<64 then return b,a,false end
    end
    local p=c+1
    if p>=4 and (p&(p-1))==0 then
      local b=0; while (1<<b)~=p do b=b+1 end
      if b>=2 and a+b<64 then return b,a,true end
    end
  end
  function M.ikili_uret(t,d)
    local op=t.op
    if t.madd then
      local c=f.d[t.madd]
      local b,a,eksi=M.carp_ayrisim(M.sabit_mi(c.b))
      if b and not eksi and op=='topla' and Y.carp_ayir then

        local rx=M.oku(c.a,1); local k=H.kazi[2]
        u32(0x8b000000|(rx<<16)|(b<<10)|(rx<<5)|k)
        local ry=M.oku_z(t.a,3)
        u32(0x8b000000|(k<<16)|(a<<10)|(ry<<5)|d); return
      end
      local rn=M.oku(c.a,1); local rm=M.oku(c.b,2); local ra=M.oku_z(t.a,3)

      u32((op=='topla' and 0x9b000000 or 0x9b008000)|(rm<<16)|(ra<<10)|(rn<<5)|d); return
    end
    if t.ubfx then
      local x=f.d[t.ubfx[1]]; local k,n=t.ubfx[2],t.ubfx[3]
      u32(0xd3400000|(k<<16)|((k+n-1)<<10)|(M.oku(x.a,1)<<5)|d); return
    end
    if t.ubfiz then
      local x=f.d[t.ubfiz[1]]; local k,n=t.ubfiz[2],t.ubfiz[3]
      u32(0xd3400000|(((64-k)%64)<<16)|((n-1)<<10)|(M.oku(x.a,1)<<5)|d); return
    end
    if t.kaydir then
      local x=f.d[t.kaydir[1]]
      local rn=M.oku_z(t.a,1); local rm=M.oku(x.a,2)
      u32(A.ikili[op]|(t.kaydir[2]<<22)|(rm<<16)|(t.kaydir[3]<<10)|(rn<<5)|d); return
    end
    if t.degil then

      local x=f.d[t.degil]
      local rn=M.oku_z(t.a,1); local rm=M.oku(x.a,2)
      u32(A.ikili[op]|(1<<21)|(rm<<16)|(rn<<5)|d); return
    end
    local sa=M.sabit_mi(t.b)
    if op=='topla' or op=='cikar' then
      if sa then
        local v=(op=='cikar') and -sa or sa
        if v>=0 and v<4096 then u32(0x91000000|(v<<10)|(M.oku(t.a,1)<<5)|d); return
        elseif v<0 and v>-4096 then u32(0xd1000000|((-v)<<10)|(M.oku(t.a,1)<<5)|d); return
        elseif v>=4096 and v<16777216 and v%4096==0 then
          u32(0x91400000|((v>>12)<<10)|(M.oku(t.a,1)<<5)|d); return
        elseif v>4096 and v<16777216 then

          u32(0x91400000|((v>>12)<<10)|(M.oku(t.a,1)<<5)|d)
          u32(0x91000000|((v&4095)<<10)|(d<<5)|d); return
        elseif v<-4096 and v>-16777216 then
          local w=-v
          u32(0xd1400000|((w>>12)<<10)|(M.oku(t.a,1)<<5)|d)
          u32(0xd1000000|((w&4095)<<10)|(d<<5)|d); return
        end
      end
    elseif op=='sola' or op=='saga' then
      if sa and sa>=0 and sa<64 then
        local rn=M.oku(t.a,1)
        if op=='sola' then u32(0xd3400000|(((64-sa)%64)<<16)|((63-sa)<<10)|(rn<<5)|d)
        elseif t.isaretsiz then u32(0xd340fc00|(sa<<16)|(rn<<5)|d)
        else u32(0x9340fc00|(sa<<16)|(rn<<5)|d) end
        return
      end
    elseif op=='carp' then
      local cb,ca,eksi=M.carp_ayrisim(sa)
      if cb and Y.carp_ayir then
        local rn=M.oku(t.a,1)
        if eksi then
          local k=H.kazi[2]; local s1=ca+cb
          u32(0xd3400000|(((64-s1)%64)<<16)|((63-s1)<<10)|(rn<<5)|k)
          u32(0xcb000000|(rn<<16)|(ca<<10)|(k<<5)|d)
        else
          u32(0x8b000000|(rn<<16)|(cb<<10)|(rn<<5)|d)
          if ca>0 then u32(0xd3400000|(((64-ca)%64)<<16)|((63-ca)<<10)|(d<<5)|d) end
        end
        return
      end
      if sa and sa>0 and (sa&(sa-1))==0 then
        local k=0; while (1<<k)~=sa do k=k+1 end
        local rn=M.oku(t.a,1)
        u32(0xd3400000|(((64-k)%64)<<16)|((63-k)<<10)|(rn<<5)|d); return
      elseif sa and sa>2 and ((sa-1)&(sa-2))==0 then
        local k=0; while (1<<k)~=(sa-1) do k=k+1 end
        local rn=M.oku(t.a,1)
        u32(0x8b000000|(rn<<16)|(k<<10)|(rn<<5)|d); return
      end
    elseif A.mantik_anlik[op] then
      if sa then
        local e=E.mantik_anlik(sa)
        if e then u32(A.mantik_anlik[op]|(e<<10)|(M.oku(t.a,1)<<5)|d); return end
      end
    end
    local rn=M.oku(t.a,1)
    local rm=M.oku(t.b,2)
    if op=='saga' and not t.isaretsiz then
      u32(0x9ac02800|(rm<<16)|(rn<<5)|d)
    else
      u32(A.ikili[op]|(rm<<16)|(rn<<5)|d)
    end
  end

  function M.kiyas_uret(t)
    if t.op=='fkiyas' then
      local single=t.ft=='f32'
      local a=M.oku(t.a,1)
      u32((single and 0x1e270000 or 0x9e670000)|(a<<5))
      local b=M.oku(t.b,2)
      u32((single and 0x1e270000 or 0x9e670000)|(b<<5)|1)
      u32(single and 0x1e212000 or 0x1e612000)

      return ({['==']=0,['!=']=1,['<']=4,['<=']=9,['>']=12,['>=']=10})[t.iliski]
    end
    if t.tst_bit then
      local ra=M.oku(t.tst_bit[1],1); local rb=M.oku(t.tst_bit[2],2)
      local k=H.kazi[3]
      u32(0x9ac02400|(rb<<16)|(ra<<5)|k)
      u32(0xf240001f|(k<<5))
      return (t.isaretsiz and A.kosul_u or A.kosul)[t.iliski]
    end
    if t.tst then
      local v=f.d[t.tst]
      local rn=M.oku(v.a,1)
      local m=M.sabit_mi(v.b)
      local e=m and E.mantik_anlik(m)
      if e then u32(0xf200001f|(e<<10)|(rn<<5))
      else u32(0xea00001f|(M.oku(v.b,2)<<16)|(rn<<5)) end
      return (t.isaretsiz and A.kosul_u or A.kosul)[t.iliski]
    end
    if t.kaydir then
      local x=f.d[t.kaydir[1]]
      local rn=M.oku(t.a,1); local rm=M.oku(x.a,2)
      u32(0xeb00001f|(t.kaydir[2]<<22)|(rm<<16)|(t.kaydir[3]<<10)|(rn<<5))
      return (t.isaretsiz and A.kosul_u or A.kosul)[t.iliski]
    end
    local sa=M.sabit_mi(t.b)
    local rn=M.oku(t.a,1)
    if sa and sa>=0 and sa<4096 then u32(0xf100001f|(sa<<10)|(rn<<5))
    elseif sa and sa<0 and sa>-4096 then u32(0xb100001f|((-sa)<<10)|(rn<<5))
    else u32(0xeb00001f|(M.oku(t.b,2)<<16)|(rn<<5)) end
    local c=(t.isaretsiz and A.kosul_u or A.kosul)[t.iliski]
    return c
  end

  function M.genislet_uret(t,d)
    local rn=M.oku(t.a,1)
    if t.bit==64 then M.tasi(d,rn); return end
    u32((t.isaretli and 0x93400000 or 0xd3400000)|((t.bit-1)<<10)|(rn<<5)|d)
  end

  function M.adres_coz(aid)
    local t=f.d[aid]
    if t.op=='topla' and not f.kayit[aid] and not f.dokum[aid] then

    end
    return nil
  end

  function M.adres_kur(t,kazi_no)
    local genislik=t.bit//8
    local taban=t.a
    local ofset=t.ofset or 0
    local indeks=t.c
    local tt=f.d[taban]

    if tt.op=='yuva_adres' and not indeks and not f.kayit[taban] then
      local o=M.yuva_ofset(tt.ofset)+ofset
      if o>=0 and o%genislik==0 and o//genislik<4096 then return 29,o//genislik,nil end
    end

    if E.exe and tt.op=='genel_adres' and not f.kayit[taban] and not f.dokum[taban]
       and tt.g and not tt.g.text_label and indeks and ofset~=0
       and ofset>=-16777216 and ofset<16777216 then
      local k=H.kazi[kazi_no]
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),tt.g,extra=ofset}
      u32(0x90000000|k); u32(0x91000000|(k<<5)|k)
      return k,nil,M.oku(indeks,kazi_no==1 and 2 or 1)
    end
    local rn=M.oku(taban,kazi_no)
    if indeks then
      if ofset~=0 then

        local k=H.kazi[kazi_no]
        if ofset>0 and ofset<4096 then u32(0x91000000|(ofset<<10)|(rn<<5)|k)
        elseif ofset<0 and ofset>-4096 then u32(0xd1000000|((-ofset)<<10)|(rn<<5)|k)
        elseif ofset>0 and ofset<16777216 then
          u32(0x91400000|((ofset>>12)<<10)|(rn<<5)|k)
          if ofset&4095~=0 then u32(0x91000000|((ofset&4095)<<10)|(k<<5)|k) end
        else
          local t2=H.kazi[kazi_no==1 and 2 or 1]
          E.immediate(ofset,t2); u32(0x8b000000|(t2<<16)|(rn<<5)|k)
        end
        rn=k
      end
      return rn,nil,M.oku(indeks,kazi_no==1 and 2 or 1)
    end
    if ofset>=0 and ofset%genislik==0 and ofset//genislik<4096 then
      return rn,ofset//genislik,nil
    end
    local k=H.kazi[kazi_no==1 and 2 or 1]
    local lo=ofset&4095
    if ofset>0 and ofset<16777216 and lo%genislik==0 then

      u32(0x91400000|((ofset>>12)<<10)|(rn<<5)|k)
      return k,lo//genislik,nil
    end
    E.immediate(ofset,k); u32(0x8b000000|(k<<16)|(rn<<5)|k)
    return k,0,nil
  end

  function M.yukle_uret(t,d)
    local gen=t.genel
    if not gen and E.exe and not t.c and t.a then
      local g=f.d[t.a]; local w=t.bit//8; local o=t.ofset or 0
      if g and g.op=='genel_adres' and g.remat and not f.kayit[t.a] and g.g and not g.g.text_label
         and o>=0 and o%w==0 and o<16777216 then gen=g end
    end
    if gen then
      local op=(t.isaretli and A.yukle_imm_s or A.yukle_imm)[t.bit]|(d<<5)|d
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),gen.g,opcode=op,width=t.bit//8,extra=t.ofset or 0}
      u32(0x90000000|d); u32(op); return
    end
    local rn,imm,ri=M.adres_kur(t,1)
    local bit=t.bit
    if ri then
      local S=(t.olcek==1 and bit>8) and ~(1<<12) or -1
      u32(((t.isaretli and A.yukle_reg_s or A.yukle_reg)[bit]&S)|(ri<<16)|(rn<<5)|d)
    else
      u32((t.isaretli and A.yukle_imm_s or A.yukle_imm)[bit]|(imm<<10)|(rn<<5)|d)
    end
  end

  function M.sakla_uret(t)
    local gen=t.genel
    if not gen and E.exe and not t.c and t.a and t.b~=t.a then
      local g=f.d[t.a]; local w=t.bit//8; local o=t.ofset or 0
      if g and g.op=='genel_adres' and g.remat and not f.kayit[t.a] and g.g and not g.g.text_label
         and o>=0 and o%w==0 and o<16777216 then gen=g end
    end
    if gen then
      local rv=M.oku_z(t.b,3); local ra=H.kazi[1]
      local op=A.sakla_imm[t.bit]|(ra<<5)|rv
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),gen.g,opcode=op,width=t.bit//8,extra=t.ofset or 0}
      u32(0x90000000|ra); u32(op); return
    end
    local rn,imm,ri=M.adres_kur(t,1)
    local rv=M.oku_z(t.b,3)
    local S=(t.olcek==1 and t.bit>8) and ~(1<<12) or -1
    if ri then u32((A.sakla_reg[t.bit]&S)|(ri<<16)|(rn<<5)|rv)
    else u32(A.sakla_imm[t.bit]|(imm<<10)|(rn<<5)|rv) end
  end

  function M.paralel(cift)

    local kalan,yukler={},{}
    for _,c in ipairs(cift) do
      if c[2]~=c[1] or c[3] or c[5] then
        if c[4] then yukler[#yukler+1]=c else kalan[#kalan+1]=c end
      end
    end
    local function kaynak_r(o) return o[2] or (o[5] and o[5].remat_reg) end
    local guvenli=true
    while #kalan>0 and guvenli do
      guvenli=false
      for i,c in ipairs(kalan) do
        local engel=false
        for j,o in ipairs(kalan) do
          if i~=j and kaynak_r(o)==c[1] then engel=true end
        end
        if not engel then
          if c[3]~=nil then E.immediate(c[3],c[1])
          elseif c[5] then M.remat_uret(c[5],c[1])
          else M.tasi(c[1],c[2]) end
          table.remove(kalan,i); guvenli=true; break
        end
      end
      if not guvenli and #kalan>0 then

        local c=kalan[1]
        for _,o in ipairs(kalan) do if kaynak_r(o) then c=o; break end end
        local s=kaynak_r(c)
        local k=H.kazi[3]
        M.tasi(k,s)
        for _,o in ipairs(kalan) do
          if o[2]==s then o[2]=k
          elseif o[5] and o[5].remat_reg==s then
            local nt={}; for kk,vv in pairs(o[5]) do nt[kk]=vv end
            nt.remat_reg=k; o[5]=nt
          end
        end
        guvenli=true
      end
    end
    if #yukler>0 then
      table.sort(yukler,function(a,b) return a[4]<b[4] end)
      local i=1
      while i<=#yukler do
        local a,b=yukler[i],yukler[i+1]
        local oa=a[4]
        if b and b[4]==oa+8 and oa>=0 and oa<=504 and oa%8==0 and a[1]~=b[1] then
          if Y.sayac then Y.sayac.dokum=Y.sayac.dokum or {}; Y.sayac.dokum[#Y.sayac.dokum+1]=E.kod_boy() end
          u32(0xa9400000|((oa//8)<<15)|(b[1]<<10)|(29<<5)|a[1]); i=i+2
        else
          M.yuva_yukle(a[1],oa); i=i+1
        end
      end
    end
  end

  function M.phi_tasi(b,s)
    local isler,ts_yaz={},{}
    local yuva_hedef,yuva_kaynak={},{}
    for _,id in ipairs(s.k) do
      local t=f.d[id]
      if t.op~='phi' then break end
      local kaynak
      for _,g in ipairs(t.girdi) do if g[1]==b then kaynak=g[2] end end
      if kaynak then
        local hd=f.kayit[id]
        local sv=M.sabit_mi(kaynak)
        local kr=f.kayit[kaynak]
        local krm=(not kr and sv==nil and f.d[kaynak] and f.d[kaynak].remat) and f.d[kaynak] or nil
        local kd=(not kr and sv==nil and not krm) and f.dokum[kaynak] or nil
        if hd then
          if kaynak~=id and f.tanimda_sakla and f.tanimda_sakla[id] then
            ts_yaz[#ts_yaz+1]={hd,f.tanimda_sakla[id]}
          end
          local ks=kd~=nil and M.yuva_ofset(kd) or nil
          if sv~=nil or krm or ks~=nil or kr~=hd then
            if ks~=nil then yuva_kaynak[ks]=true end
            local sk=kr and ('r'..kr) or (krm and krm.remat_reg and ('r'..krm.remat_reg)) or (ks~=nil and ('s'..ks)) or nil
            isler[#isler+1]={dk='r'..hd,dr=hd,sk=sk,sr=kr,ss=ks,sv=sv,rm=krm}
          end
        elseif f.dokum[id] then
          local ds=M.yuva_ofset(f.dokum[id])
          local ks=kd~=nil and M.yuva_ofset(kd) or nil
          if ks~=ds or kr or sv~=nil or krm then
            yuva_hedef[ds]=true
            if ks~=nil then yuva_kaynak[ks]=true end
            local sk=kr and ('r'..kr) or (krm and krm.remat_reg and ('r'..krm.remat_reg)) or (ks~=nil and ('s'..ks)) or nil
            isler[#isler+1]={dk='s'..ds,ds=ds,dd=f.dokum[id],sk=sk,sr=kr,ss=ks,sv=sv,rm=krm}
          end
        end
      end
    end
    local yuva_cakis=false
    for ds in pairs(yuva_hedef) do if yuva_kaynak[ds] then yuva_cakis=true; break end end
    if not yuva_cakis then
      local cift,dok_yaz={},{}
      for _,c in ipairs(isler) do
        if c.dr then
          if c.sv~=nil then cift[#cift+1]={c.dr,nil,c.sv}
          elseif c.sr then cift[#cift+1]={c.dr,c.sr}
          elseif c.rm then cift[#cift+1]={c.dr,nil,nil,nil,c.rm}
          elseif c.ss~=nil then cift[#cift+1]={c.dr,nil,nil,c.ss}
          else cift[#cift+1]={c.dr,nil,0} end
        else
          if c.sv==0 then dok_yaz[#dok_yaz+1]={31,c.dd}
          elseif c.sr then dok_yaz[#dok_yaz+1]={c.sr,c.dd}
          else
            local k=H.kazi[1]
            if c.sv~=nil then E.immediate(c.sv,k)
            elseif c.rm then M.remat_uret(c.rm,k)
            elseif c.ss~=nil then M.yuva_yukle(k,c.ss)
            else E.immediate(0,k) end
            M.yuva_sakla(k,c.ds)
          end
        end
      end
      if #dok_yaz>0 then M.yuva_sakla_toplu(dok_yaz) end
      M.paralel(cift)
    else

      local k_sakla,k_gec=H.kazi[1],H.kazi[2]
      local function uret(c)
        if c.dr then
          if c.sv~=nil then E.immediate(c.sv,c.dr)
          elseif c.rm then M.remat_uret(c.rm,c.dr)
          elseif c.ss~=nil then M.yuva_yukle(c.dr,c.ss)
          elseif c.sr then M.tasi(c.dr,c.sr)
          else E.immediate(0,c.dr) end
        else
          if c.sv==0 then M.yuva_sakla(31,c.ds)
          elseif c.sr then M.yuva_sakla(c.sr,c.ds)
          else
            if c.sv~=nil then E.immediate(c.sv,k_gec)
            elseif c.rm then M.remat_uret(c.rm,k_gec)
            elseif c.ss~=nil then M.yuva_yukle(k_gec,c.ss)
            else E.immediate(0,k_gec) end
            M.yuva_sakla(k_gec,c.ds)
          end
        end
      end
      while #isler>0 do
        local ilerledi=false
        for i,c in ipairs(isler) do
          local engel=false
          for j,o in ipairs(isler) do
            if i~=j and o.sk==c.dk then engel=true; break end
          end
          if not engel then
            uret(c); table.remove(isler,i); ilerledi=true; break
          end
        end
        if not ilerledi then
          local c=isler[1]
          for _,o in ipairs(isler) do if o.sk then c=o; break end end
          local sk=c.sk
          if c.ss~=nil then M.yuva_yukle(k_sakla,c.ss)
          else M.tasi(k_sakla,c.sr or c.rm.remat_reg) end
          M.son_yuk=nil; M.kazi_ofset[k_sakla]=nil
          for _,o in ipairs(isler) do
            if o.sk==sk then
              if o.rm then
                local nt={}; for kk,vv in pairs(o.rm) do nt[kk]=vv end
                nt.remat_reg=k_sakla; o.rm=nt; o.sk='r'..k_sakla
              else
                o.sr=k_sakla; o.ss=nil; o.sk='r'..k_sakla
              end
            end
          end
        end
      end
    end
    if #ts_yaz>0 then M.yuva_sakla_toplu(ts_yaz) end
  end

  local abi_reg={0,1,2,3,4,5,6,7}

  function M.kaydet(t)
    local L=f.cagri_kaydet and f.cagri_kaydet[t.konum]
    if L then
      local yaz={}
      for _,x in ipairs(L) do
        local oa=M.yuva_ofset(x[2])
        if x[4]~=false and not (M.kayitli_yuva and x[3] and M.kayitli_yuva[oa]==x[3]) then
          yaz[#yaz+1]=x
        end
      end
      if #yaz>0 then M.yuva_sakla_toplu(yaz) end
    end
    return L
  end
  function M.geri_yukle(L)
    if L then
      local yuk={}
      for _,x in ipairs(L) do if x[5]~=false then yuk[#yuk+1]=x end end
      local i=1
      while i<=#yuk do
        local a,b=yuk[i],yuk[i+1]
        local oa=M.yuva_ofset(a[2])
        if b and b[2]==a[2]+8 and oa>=0 and oa<=504 and oa%8==0 and a[1]~=b[1] then
          if Y.sayac then Y.sayac.dokum=Y.sayac.dokum or {}; Y.sayac.dokum[#Y.sayac.dokum+1]=E.kod_boy() end
          u32(0xa9400000|((oa//8)<<15)|(b[1]<<10)|(29<<5)|a[1]); i=i+2
        else
          M.yuva_yukle(a[1],oa); i=i+1
        end
      end
    end
  end
  function M.cagri_uret(t,d)
    local L=M.kaydet(t)
    M.cagri_uret_ic(t,d)
    M.geri_yukle(L)
  end
  function M.cagri_uret_ic(t,d)
    local n=#t.args
    local tasma=math.max(0,n-8)
    local golge=(tasma*8+15)//16*16
    if golge>0 then u32(0xd10003ff|(golge<<10)) end

    for i=9,n do
      local r=M.oku(t.args[i],1)
      u32(0xf90003e0|(((i-9)*8//8)<<10)|r)
    end

    local hedef_r
    if t.dolayli then hedef_r=H.kazi[2]; M.tasi(hedef_r,M.oku(t.dolayli,3)) end
    local cift={}
    for i=1,math.min(8,n) do
      local a=t.args[i]
      local sv=M.sabit_mi(a)
      if sv then cift[#cift+1]={abi_reg[i],nil,sv}
      elseif f.kayit[a] then cift[#cift+1]={abi_reg[i],f.kayit[a]}
      elseif f.d[a].remat then cift[#cift+1]={abi_reg[i],nil,nil,nil,f.d[a]}
      else cift[#cift+1]={abi_reg[i],nil,nil,M.yuva_ofset(f.dokum[a])} end
    end
    M.paralel(cift)
    if t.dis then
      local y=E.builtins[t.dis]
      if t.abi=='float64' then
        for i=1,math.min(8,n) do u32(0x9e670000|((i-1)<<5)|(i-1)) end
      end
      E.external(y[1])
      if t.abi=='float64' then u32(0x9e660000|(0<<5)|0)
      elseif t.abi=='int' then u32(0x93407c00)
      elseif t.abi=='void' then u32(0xd2800000) end
      E.normalize(y[4],0)
    elseif t.dolayli then
      u32(0xd63f0000|(hedef_r<<5))
    else
      E.jump(E.entries[t.ad],false,true)
    end
    if golge>0 then u32(0x910003ff|(golge<<10)) end
    M.tasi(d,0)
  end

  function M.ic_uret(t,d)
    local dugum=t.dugum
    local yeni={'call',dugum[2],{},type=dugum.type,yb_hazir=true}
    for k,v in pairs(dugum) do if type(k)=='string' then yeni[k]=v end end

    for i,a in ipairs(t.args) do
      local sv=M.sabit_mi(a)
      if sv then yeni[3][i]={'num',sv,type=dugum[3][i].type}
      else yeni[3][i]={'ybreg',i-1,type=dugum[3][i].type} end
    end
    local cift={}
    for i,a in ipairs(t.args) do
      local sv=M.sabit_mi(a)
      if sv then cift[#cift+1]={i-1,nil,sv}
      elseif f.kayit[a] then cift[#cift+1]={i-1,f.kayit[a]}
      elseif f.d[a].remat then cift[#cift+1]={i-1,nil,nil,nil,f.d[a]}
      else cift[#cift+1]={i-1,nil,nil,M.yuva_ofset(f.dokum[a])} end
    end
    local L=M.kaydet(t)
    M.paralel(cift)
    E.generate(yeni)
    M.tasi(d,0)
    M.geri_yukle(L)
  end

  function M.atomik_uret(t,d)
    local rn=M.oku(t.a,1)
    local alt=t.alt
    if alt=='atomik_oku' then u32(0xc8dffc00|(rn<<5)|d); return end
    local rv=M.oku(t.b,2)
    if alt=='atomik_yaz' then u32(0xc89ffc00|(rn<<5)|rv); M.tasi(d,rv); return end
    local t1,t2,st=12,13,14
    if alt=='atomik_ekle' then
      local l=E.label(); E.mark(l)
      u32(0xc85ffc00|(rn<<5)|t1)
      u32(0x8b000000|(rv<<16)|(t1<<5)|t2)
      u32(0xc800fc00|(st<<16)|(rn<<5)|t2)
      E.cbnz(st,l)
      M.tasi(d,t1)
    else
      local rc=M.oku(t.c,3)
      local l,son=E.label(),E.label()
      E.mark(l)
      u32(0xc85ffc00|(rn<<5)|t1)
      u32(0xeb00001f|(rv<<16)|(t1<<5))
      E.kosul_dal(son,1)
      u32(0xc800fc00|(st<<16)|(rn<<5)|rc)
      E.cbnz(st,l)
      E.mark(son)
      u32(0xd5033f5f)
      M.tasi(d,t1)
    end
  end

  function M.float_uret(t,d)
    local ft=t.ft or 'f64'
    local ra=M.oku(t.a,1)
    u32((ft=='f32' and 0x1e270000 or 0x9e670000)|(ra<<5)|0)
    if t.op=='fkarekok' then
      u32(ft=='f32' and 0x1e21c000 or 0x1e61c000)
    elseif t.op=='fters' then
      u32(ft=='f32' and 0x1e214000 or 0x1e614000)
    else
      local rb=M.oku(t.b,2)
      u32((ft=='f32' and 0x1e270000 or 0x9e670000)|(rb<<5)|1)
      if t.op=='fkiyas' then
        u32(ft=='f32' and 0x1e212000 or 0x1e612000)
        local c=({['==']=0,['!=']=1,['<']=4,['<=']=9,['>']=12,['>=']=10})[t.iliski]
        u32(0x9a9f07e0|((c~1)<<12)|d); return
      end
      local ar=({ftopla=0x28,fcikar=0x38,fcarp=0x08,fbol=0x18})[t.op]
      u32((ft=='f32' and 0x1e210000 or 0x1e610000)|(ar<<8))
    end
    u32((ft=='f32' and 0x1e260000 or 0x9e660000)|(0<<5)|d)
  end

  function M.donusum_uret(t,d)
    local ra=M.oku(t.a,1)
    if t.op=='f2f' then
      u32((t.kf=='f32' and 0x1e270000 or 0x9e670000)|(ra<<5)|0)
      u32(t.hf=='f32' and 0x1e624000 or 0x1e22c000)
      u32((t.hf=='f32' and 0x1e260000 or 0x9e660000)|(0<<5)|d)
    elseif t.op=='i2f' then
      u32((t.hf=='f32' and 0x9e220000 or 0x9e620000)|(t.isaretsiz and 0x10000 or 0)|(ra<<5)|0)
      u32((t.hf=='f32' and 0x1e260000 or 0x9e660000)|(0<<5)|d)
    else
      local invalid,done=E.label(),E.label()
      u32((t.kf=='f32' and 0x1e270000 or 0x9e670000)|(ra<<5))
      local function bound(v)
        local bits=string.unpack(t.kf=='f32' and '<I4' or '<i8',string.pack(t.kf=='f32' and '<f' or '<d',v))
        E.immediate(bits,H.kazi[2])
        u32((t.kf=='f32' and 0x1e270000 or 0x9e670000)|(H.kazi[2]<<5)|1)
        u32(t.kf=='f32' and 0x1e212000 or 0x1e612000)
      end
      bound(t.isaretsiz and 18446744073709551616.0 or 9223372036854775808.0)
      E.kosul_dal(invalid,2)
      bound(t.isaretsiz and 0.0 or -9223372036854775808.0)
      E.kosul_dal(invalid,4)
      u32((t.kf=='f32' and 0x9e380000 or 0x9e780000)|(t.isaretsiz and 0x10000 or 0)|d)
      E.jump(done);E.mark(invalid);u32(0xd4200000);E.mark(done)
    end
  end

  function M.bol_uret(t,d)
    local rn=M.oku(t.a,1)
    local sv=M.sabit_mi(t.b)
    local rm
    if sv then
      if sv==0 then u32(0xd4200000); return end
      rm=H.kazi[2]; E.immediate(sv,rm)
    else
      rm=M.oku(t.b,2)
      local ok=E.label()
      u32(0xf100001f|(rm<<5))
      E.kosul_dal(ok,1)
      u32(0xd4200000)
      E.mark(ok)
    end
    local q=(t.op=='kalan') and H.kazi[3] or d
    u32((t.isaretsiz and 0x9ac00800 or 0x9ac00c00)|(rm<<16)|(rn<<5)|q)
    if t.op=='kalan' then u32(0x9b008000|(rm<<16)|(rn<<10)|(q<<5)|d) end
  end

  function M.komut(t,b)
    local op=t.op
    if op=='sabit' then

      if f.kayit[t.id] then
        E.immediate(t.s,f.kayit[t.id])
        if f.tanimda_sakla and f.tanimda_sakla[t.id] then
          M.yuva_sakla(f.kayit[t.id],M.yuva_ofset(f.tanimda_sakla[t.id]))
        end
      end
      return
    end
    if op=='phi' or op=='param' or t.kaynasik or t.remat then return end
    local d=M.hedef(t.id)
    if op=='topla' or op=='cikar' or op=='carp' or op=='ve' or op=='veya'
       or op=='xor' or op=='sola' or op=='saga' then M.ikili_uret(t,d)
    elseif op=='bol' or op=='kalan' then M.bol_uret(t,d)
    elseif op=='kiyas' then
      local c=M.kiyas_uret(t)
      u32(0x9a9f07e0|((c~1)<<12)|d)
    elseif op=='sec' then
      local c
      if t.bayrak_yeniden then

        local k=f.d[t.kaynasik_kiyas]; c=(k.isaretsiz and A.kosul_u or A.kosul)[k.iliski]
      elseif t.kaynasik_kiyas then c=M.kiyas_uret(f.d[t.kaynasik_kiyas])
      elseif t.tst then c=M.kiyas_uret({tst=t.tst,tst_bit=t.tst_bit,iliski='!='})
      else u32(0xf100001f|(M.oku(t.a,1)<<5)); c=1 end
      if t.csop then
        local rn=M.oku_z(t.csop[2],2)
        local cc=t.csop[3] and (c~1) or c
        u32(t.csop[1]|(rn<<16)|(cc<<12)|(rn<<5)|d)
      else
      local sb=not f.kayit[t.b] and M.sabit_mi(t.b)
      local sc=not f.kayit[t.c] and M.sabit_mi(t.c)
      if sb==1 and sc==0 then u32(0x9a9f07e0|((c~1)<<12)|d)
      elseif sb==0 and sc==1 then u32(0x9a9f07e0|(c<<12)|d)
      elseif sb==-1 and sc==0 then u32(0xda9f03e0|((c~1)<<12)|d)
      elseif sb==0 and sc==-1 then u32(0xda9f03e0|(c<<12)|d)
      elseif sb==1 then u32(0x9a800400|(31<<16)|((c~1)<<12)|(M.oku_z(t.c,2)<<5)|d)
      elseif sc==1 then u32(0x9a800400|(31<<16)|(c<<12)|(M.oku_z(t.b,3)<<5)|d)
      elseif sb==-1 then u32(0xda800000|(31<<16)|((c~1)<<12)|(M.oku_z(t.c,2)<<5)|d)
      elseif sc==-1 then u32(0xda800000|(31<<16)|(c<<12)|(M.oku_z(t.b,3)<<5)|d)
      else u32(0x9a800000|(M.oku_z(t.c,2)<<16)|(c<<12)|(M.oku_z(t.b,3)<<5)|d) end
      end
    elseif op=='genislet' then M.genislet_uret(t,d)
    elseif op=='tersle' then u32(0xcb0003e0|(M.oku(t.a,1)<<16)|d)
    elseif op=='bitnot' then u32(0xaa2003e0|(M.oku(t.a,1)<<16)|d)
    elseif op=='yukle' then M.yukle_uret(t,d)
    elseif op=='sakla' then M.sakla_uret(t); return
    elseif op=='yuva_adres' then
      local o=M.yuva_ofset(t.ofset)
      if o<4096 then u32(0x910003a0|(o<<10)|d)
      else u32(0x914003a0|((o//4096)<<10)|d)
        if o%4096~=0 then u32(0x91000000|((o%4096)<<10)|(d<<5)|d) end end
    elseif op=='genel_adres' then
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),t.g}
      u32(0x90000000|d); u32(0x91000000|(d<<5)|d)
    elseif op=='islev_adres' then
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),{text_label=E.entries[t.ad]}}
      u32(0x90000000|d); u32(0x91000000|(d<<5)|d)
    elseif op=='metin' then
      local l=E.label(); E.data[#E.data+1]={l,t.s..'\0'}
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),{text_label=l}}
      u32(0x90000000|d); u32(0x91000000|(d<<5)|d)
    elseif op=='cagri' then M.cagri_uret(t,d)
    elseif op=='ic' then M.ic_uret(t,d)
    elseif op=='atomik' then M.atomik_uret(t,d)
    elseif op=='bkopya' or op=='bsifir' then M.blok_bellek_uret(t,d)
    elseif op=='bit_say' then
      local rn=M.oku(t.a,1)
      u32(0x9e670000|(rn<<5)|0); u32(0x0e205800); u32(0x0e31b800)
      u32(0x9e660000|(0<<5)|d)
    elseif op=='ilk_bit' then
      local rn=M.oku(t.a,1); u32(0xdac00000|(rn<<5)|d); u32(0xdac01000|(d<<5)|d)
    elseif op=='son_bit' then
      local rn=M.oku(t.a,1); local k=H.kazi[2]
      u32(0xdac01000|(rn<<5)|d); E.immediate(63,k)
      u32(0xcb000000|(d<<16)|(k<<5)|d)
    elseif op=='bayt_ters' then u32(0xdac00c00|(M.oku(t.a,1)<<5)|d)
    elseif op=='bit_ters' then u32(0xdac00000|(M.oku(t.a,1)<<5)|d)
    elseif op=='carp_yuksek' then
      u32(0x9bc07c00|(M.oku(t.b,2)<<16)|(M.oku(t.a,1)<<5)|d)
    elseif op=='carp_yuksek_s' then
      u32(0x9b407c00|(M.oku(t.b,2)<<16)|(M.oku(t.a,1)<<5)|d)
    elseif op=='ongetir' then
      local o=t.ofset or 0
      local rn=M.oku(t.a,1)
      if o>=0 and o%8==0 and o//8<4096 then
        u32(0xf9800000|((o//8)<<10)|(rn<<5))
      else
        local k=H.kazi[2]
        E.immediate(o,k); u32(0x8b000000|(k<<16)|(rn<<5)|k)
        u32(0xf9800000|(k<<5))
      end
      return
    elseif op=='bekle' then u32(0xd503203f); return
    elseif op=='ftopla' or op=='fcikar' or op=='fcarp' or op=='fbol'
        or op=='fkiyas' or op=='fkarekok' or op=='fters' then M.float_uret(t,d)
    elseif op=='f2f' or op=='i2f' or op=='f2i' then M.donusum_uret(t,d)
    elseif op=='dal' or op=='kosul' or op=='don' or op=='tuzak' then return
    else E.hata('YB: uretilemeyen komut '..op) end
    M.hedef_bitir(t.id,d)
  end

  function M.blok_bellek_uret(t,d)
    local rd=M.oku(t.a,1)
    local rs=t.b and M.oku(t.b,2) or nil
    local n=t.boy
    local parca={}
    local o=0
    while n-o>=16 do parca[#parca+1]={o,16}; o=o+16 end
    while n-o>=8 do parca[#parca+1]={o,8}; o=o+8 end
    if t.op=='bsifir' and n>=64 then

      u32(0x6e201c00)
      local o=0
      while n-o>=32 and o<=992 do u32(0xad000000|((o//16)<<15)|(0<<10)|(rd<<5)|0); o=o+32 end
      while n-o>=16 do u32(0x3d800000|((o//16)<<10)|(rd<<5)|0); o=o+16 end
      while n-o>=8 do u32(0xf9000000|((o//8)<<10)|(rd<<5)|31); o=o+8 end
      if f.kayit[t.id] or f.dokum[t.id] then M.tasi(d,rd) end; return
    end
    if t.op=='bkopya' and not t.tasi and n>=64 then

      local o=0
      while n-o>=64 and o+32<=992 do
        u32(0xad400000|((o//16)<<15)|(1<<10)|(rs<<5)|0)
        u32(0xad400000|(((o+32)//16)<<15)|(3<<10)|(rs<<5)|2)
        u32(0xad000000|((o//16)<<15)|(1<<10)|(rd<<5)|0)
        u32(0xad000000|(((o+32)//16)<<15)|(3<<10)|(rd<<5)|2)
        o=o+64
      end
      while n-o>=32 and o<=992 do
        u32(0xad400000|((o//16)<<15)|(1<<10)|(rs<<5)|0)
        u32(0xad000000|((o//16)<<15)|(1<<10)|(rd<<5)|0); o=o+32
      end
      while n-o>=16 do
        u32(0x3dc00000|((o//16)<<10)|(rs<<5)|0); u32(0x3d800000|((o//16)<<10)|(rd<<5)|0); o=o+16
      end
      while n-o>=8 do
        local r=H.kazi[3]
        u32(0xf9400000|((o//8)<<10)|(rs<<5)|r); u32(0xf9000000|((o//8)<<10)|(rd<<5)|r); o=o+8
      end
      if f.kayit[t.id] or f.dokum[t.id] then M.tasi(d,rd) end; return
    end
    if t.op=='bsifir' then
      if n>=16 then u32(0x6e201c00) end
      for _,c in ipairs(parca) do
        if c[2]==16 then u32(0x3d800000|((c[1]//16)<<10)|(rd<<5)|0)
        else u32(0xf9000000|((c[1]//8)<<10)|(rd<<5)|31) end
      end
    elseif t.tasi then
      local v,x=0,0
      local kayitlar={}
      for i,c in ipairs(parca) do
        if c[2]==16 then
          u32(0x3dc00000|((c[1]//16)<<10)|(rs<<5)|v); kayitlar[i]={'v',v}; v=v+1
        else
          x=x+1; local r=H.kazi[x==1 and 3 or 2]
          u32(0xf9400000|((c[1]//8)<<10)|(rs<<5)|r); kayitlar[i]={'x',r}
        end
      end
      for i,c in ipairs(parca) do
        local k=kayitlar[i]
        if k[1]=='v' then u32(0x3d800000|((c[1]//16)<<10)|(rd<<5)|k[2])
        else u32(0xf9000000|((c[1]//8)<<10)|(rd<<5)|k[2]) end
      end
    else
      for _,c in ipairs(parca) do
        if c[2]==16 then
          u32(0x3dc00000|((c[1]//16)<<10)|(rs<<5)|0)
          u32(0x3d800000|((c[1]//16)<<10)|(rd<<5)|0)
        else
          local r=H.kazi[3]
          u32(0xf9400000|((c[1]//8)<<10)|(rs<<5)|r)
          u32(0xf9000000|((c[1]//8)<<10)|(rd<<5)|r)
        end
      end
    end
    if f.kayit[t.id] or f.dokum[t.id] then M.tasi(d,rd) end
  end

  function M.hedef_coz(b)
    local n=0
    while b and M.elenen and M.elenen[b] and n<64 do b=f.d[b.k[#b.k]].hedef; n=n+1 end
    return b
  end
  function M.kosul_uret(son,sonraki)
    son={a=son.a,kaynasik_kiyas=son.kaynasik_kiyas,tst=son.tst,tst_bit=son.tst_bit,
         dogru=M.hedef_coz(son.dogru),yanlis=M.hedef_coz(son.yanlis)}
    if not son.kaynasik_kiyas and not son.tst then
      local sv=M.sabit_mi(son.a)
      if sv~=nil then
        local h=(sv~=0) and son.dogru or son.yanlis
        if h~=sonraki then E.jump(h.etiket) end
        return
      end
    end

    if M.tbz_ok and E.tbz then
      local function tek_bit(m)
        if not m or m==0 or (m&(m-1))~=0 then return nil end
        if m==math.mininteger then return 63 end
        local b=0; while (1<<b)~=m do b=b+1 end; return b
      end
      local tr,tbit,sifir_mi
      if son.tst then
        if son.tst_bit then
          local ra=M.oku(son.tst_bit[1],1); local rb=M.oku(son.tst_bit[2],2)
          local k=H.kazi[3]; u32(0x9ac02400|(rb<<16)|(ra<<5)|k)
          tr,tbit,sifir_mi=k,0,false
        else
          local v=f.d[son.tst]; local b=tek_bit(M.sabit_mi(v.b))
          if b then tr,tbit,sifir_mi=M.oku(v.a,1),b,false end
        end
      elseif son.kaynasik_kiyas then
        local k=f.d[son.kaynasik_kiyas]
        if k.op=='kiyas' then
          if k.tst_bit and (k.iliski=='==' or k.iliski=='!=') then
            local ra=M.oku(k.tst_bit[1],1); local rb=M.oku(k.tst_bit[2],2)
            local kk=H.kazi[3]; u32(0x9ac02400|(rb<<16)|(ra<<5)|kk)
            tr,tbit,sifir_mi=kk,0,(k.iliski=='==')
          elseif k.tst and (k.iliski=='==' or k.iliski=='!=') then
            local v=f.d[k.tst]; local b=tek_bit(M.sabit_mi(v.b))
            if b then tr,tbit,sifir_mi=M.oku(v.a,1),b,(k.iliski=='==') end
          elseif not k.tst and not k.kaydir and not k.isaretsiz and M.sabit_mi(k.b)==0
                 and (k.iliski=='<' or k.iliski=='>=') then
            tr,tbit,sifir_mi=M.oku(k.a,1),63,(k.iliski=='>=')
          end
        end
      end
      if tr then
        local function dal(l,sifir) if sifir then E.tbz(tr,tbit,l) else E.tbnz(tr,tbit,l) end end
        if sonraki==son.yanlis then dal(son.dogru.etiket,sifir_mi)
        elseif sonraki==son.dogru then dal(son.yanlis.etiket,not sifir_mi)
        else dal(son.dogru.etiket,sifir_mi); E.jump(son.yanlis.etiket) end
        return
      end
    end

    if Y.cbz_ok and not son.tst then
      local r,sifir_mi
      if son.kaynasik_kiyas then
        local k=f.d[son.kaynasik_kiyas]
        if k.op=='kiyas' and not k.tst and not k.kaydir and M.sabit_mi(k.b)==0
           and (k.iliski=='==' or k.iliski=='!=') then
          r=M.oku(k.a,1); sifir_mi=(k.iliski=='==')
        end
      else r=M.oku(son.a,1); sifir_mi=false end
      if r then
        local function dal(l,sifir) if sifir then E.cbz(r,l) else E.cbnz(r,l) end end
        if sonraki==son.yanlis then dal(son.dogru.etiket,sifir_mi)
        elseif sonraki==son.dogru then dal(son.yanlis.etiket,not sifir_mi)
        else dal(son.dogru.etiket,sifir_mi); E.jump(son.yanlis.etiket) end
        return
      end
    end
    local c
    if son.kaynasik_kiyas then c=M.kiyas_uret(f.d[son.kaynasik_kiyas])
    elseif son.tst then c=M.kiyas_uret({tst=son.tst,tst_bit=son.tst_bit,iliski='!='})
    else u32(0xf100001f|(M.oku(son.a,1)<<5)); c=1 end
    if sonraki==son.yanlis then
      E.kosul_dal(son.dogru.etiket,c)
    elseif sonraki==son.dogru then
      E.kosul_dal(son.yanlis.etiket,A.ters[c])
    else
      E.kosul_dal(son.dogru.etiket,c); E.jump(son.yanlis.etiket)
    end
  end

  function M.basit_baslik(h)
    local n=#h.k
    local son=n>0 and f.d[h.k[n]]
    if not son or son.op~='kosul' then return false end
    for i=1,n-1 do
      local t=f.d[h.k[i]]
      if t.op~='phi' and not (t.op=='kiyas' and t.kaynasik and son.kaynasik_kiyas==t.id) then return false end
    end
    if son.kaynasik_kiyas then
      local k=f.d[son.kaynasik_kiyas]
      if k.blok~=h then return false end
    end
    return true
  end

  function M.blok_uret(b,sonraki)
    Y.hiza_iste(f,E,b,H)
    E.mark(b.etiket)
    M.kayitli_yuva={}; M.son_yuk=nil; M.kazi_ofset={}; M.kazi_konum=E.kod_boy()
    local sayac_kayit
    if Y.sayac and E.sayac_global then
      local L=Y.sayac.liste; local idx=#L
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),E.sayac_global,extra=idx*8}
      u32(0x90000000|16); u32(0x91000000|(16<<5)|16)
      u32(0xf9400211); u32(0x91000631); u32(0xf9000211)
      sayac_kayit={f.ad,b.no,E.kod_boy()}; L[idx+1]=sayac_kayit
    end
    local n=#b.k
    local function cift_taban(t)
      if t.genel or t.c or t.bit~=64 then return nil end
      local rn=f.kayit[t.a]
      if rn then return rn,t.ofset or 0 end
      local ta=f.d[t.a]
      if ta and ta.op=='yuva_adres' and not f.dokum[t.a] then
        return 29,M.yuva_ofset(ta.ofset)+(t.ofset or 0)
      end
    end
    local i=1
    while i<=n do
      local t=f.d[b.k[i]]
      if not Y.terminal[t.op] then
        local t2=(i<n) and f.d[b.k[i+1]]
        local birlesti=false
        if t2 and not Y.terminal[t2.op] and not t.kaynasik and not t2.kaynasik and t.op==t2.op then
          if t.op=='yukle' then
            local rn1,o1=cift_taban(t); local rn2,o2=cift_taban(t2)
            local d1,d2=f.kayit[t.id],f.kayit[t2.id]
            if rn1 and rn1==rn2 and d1 and d2 and d1~=d2 and d1~=rn1 then
              if o2==o1+8 and o1>=0 and o1<=504 and o1%8==0 then
                u32(0xa9400000|((o1//8)<<15)|(d2<<10)|(rn1<<5)|d1)
                M.hedef_bitir(t.id,d1); M.hedef_bitir(t2.id,d2); birlesti=true
              elseif o1==o2+8 and o2>=0 and o2<=504 and o2%8==0 then
                u32(0xa9400000|((o2//8)<<15)|(d1<<10)|(rn1<<5)|d2)
                M.hedef_bitir(t.id,d1); M.hedef_bitir(t2.id,d2); birlesti=true
              end
            end
          elseif t.op=='sakla' then
            local rn1,o1=cift_taban(t); local rn2,o2=cift_taban(t2)
            local r1=f.kayit[t.b] or (M.sabit_mi(t.b)==0 and 31 or nil)
            local r2=f.kayit[t2.b] or (M.sabit_mi(t2.b)==0 and 31 or nil)
            if rn1 and rn1==rn2 and r1 and r2 then
              if o2==o1+8 and o1>=0 and o1<=504 and o1%8==0 then
                if rn1==29 and M.kayitli_yuva then M.kayitli_yuva[o1]=nil; M.kayitli_yuva[o1+8]=nil end
                u32(0xa9000000|((o1//8)<<15)|(r2<<10)|(rn1<<5)|r1); birlesti=true
              elseif o1==o2+8 and o2>=0 and o2<=504 and o2%8==0 then
                if rn1==29 and M.kayitli_yuva then M.kayitli_yuva[o2]=nil; M.kayitli_yuva[o2+8]=nil end
                u32(0xa9000000|((o2//8)<<15)|(r1<<10)|(rn1<<5)|r2); birlesti=true
              end
            end
          end
        end
        if birlesti then i=i+2 else M.komut(t,b); i=i+1 end
      else i=i+1 end
    end
    local son=f.d[b.k[n]]
    if not son or not Y.terminal[son.op] then return end
    if son.op=='dal' then
      M.phi_tasi(b,son.hedef)
      local h=M.hedef_coz(son.hedef)
      if h~=sonraki and Y.dongu_dondur and M.duz_sira[h]<=M.duz_sira[b] and M.basit_baslik(h) then

        M.kosul_uret(f.d[h.k[#h.k]],sonraki)
      elseif h~=sonraki then E.jump(h.etiket) end
    elseif son.op=='kosul' then
      M.kosul_uret(son,sonraki)
    elseif son.op=='don' then
      M.oku_hedef(son.a,0)
      if f.cercevesiz then u32(0xd65f03c0) else E.jump(f.bitis) end
    elseif son.op=='tuzak' then u32(0xd4200000) end
  end
  local blok_uret_ic=M.blok_uret
  function M.blok_uret(b,sonraki)
    blok_uret_ic(b,sonraki)
    local L=Y.sayac and Y.sayac.liste
    if L and #L>0 and L[#L][4]==nil and L[#L][2]==b.no and L[#L][1]==f.ad then L[#L][4]=E.kod_boy() end
  end

  function M.giris_cikis(frame,kalici)
    f.cercevesiz=frame==0 and #kalici==0 and f.param_sayisi<=8
    if f.cercevesiz then
      for _,b in ipairs(f.duz) do for _,id in ipairs(b.k) do
        local op=f.d[id].op
        if op=='cagri' or op=='ic' then f.cercevesiz=false end
      end end
    end
    return function(bas)
      if f.cercevesiz then if not bas then u32(0xd65f03c0) end;return end
      if bas then
        u32(0xa9bf7bfd)

        if frame>65536 then
          u32(0x910003f0)
          E.immediate(frame//4096,17)
          local p=E.label(); E.mark(p)
          u32(0xd1400610); u32(0x3940021f)
          u32(0xf1000631); E.kosul_dal(p,1)
          if frame%4096~=0 then
            u32(0xd1000210|((frame%4096)<<10)); u32(0x3940021f)
          end
          u32(0xd14003ff|((frame//4096)<<10))
          if frame%4096~=0 then u32(0xd10003ff|((frame%4096)<<10)) end
        elseif frame>0 then
          if frame>=4096 then u32(0xd14003ff|((frame//4096)<<10)) end
          if frame%4096~=0 then u32(0xd10003ff|((frame%4096)<<10)) end
        end
        u32(0x910003fd)
        local i=1
        while i<=#kalici do
          local r=kalici[i]
          if kalici[i+1] then
            u32(0xa9000000|(((i-1)*8//8)<<15)|(kalici[i+1]<<10)|(29<<5)|r); i=i+2
          else
            u32(0xf9000000|(((i-1)*8//8)<<10)|(29<<5)|r); i=i+1
          end
        end
      else
        local i=1
        while i<=#kalici do
          local r=kalici[i]
          if kalici[i+1] then
            u32(0xa9400000|(((i-1)*8//8)<<15)|(kalici[i+1]<<10)|(29<<5)|r); i=i+2
          else
            u32(0xf9400000|(((i-1)*8//8)<<10)|(29<<5)|r); i=i+1
          end
        end

        if frame>=4096 then
          u32(0x914003ff|((frame//4096)<<10))
          if frame%4096~=0 then u32(0x910003ff|((frame%4096)<<10)) end
        elseif frame>0 then
          u32(0x910003ff|(frame<<10))
        end
        u32(0xa8c17bfd)
        u32(0xd65f03c0)
      end
    end
  end

  function M.uret()
    local kalici=f.kalici_kayitlar
    f.yuva_taban=(#kalici*8+15)//16*16
    local frame=(f.yuva_taban+f.yuva+15)//16*16
    if frame>16773120 then E.hata('YB: cerceve 16 MiB sinirini asti') end
    f.frame=frame
    for _,b in ipairs(f.duz) do b.etiket=E.label() end
    f.bitis=E.label()
    local kap=M.giris_cikis(frame,kalici)

    if Y.islev_hiza>4 then E.hiza(Y.islev_hiza,Y.islev_hiza) end
    E.mark(f.giris_etiketi)
    kap(true)

    local cift,ts_yaz={},{}
    for _,b in ipairs(f.duz) do
      for _,id in ipairs(b.k) do
        local t=f.d[id]
        if t.op=='param' then
          local hd=f.kayit[id]
          if t.sira<=8 then
            if hd then cift[#cift+1]={hd,t.sira-1}
            elseif f.dokum[id] then M.yuva_sakla(t.sira-1,M.yuva_ofset(f.dokum[id])) end
          else
            local o=frame+16+(t.sira-9)*8

            if hd then cift[#cift+1]={hd,nil,nil,o}
            elseif f.dokum[id] then
              local r=H.kazi[1]
              if o//8<4096 then u32(0xf9400000|((o//8)<<10)|(29<<5)|r)
              else E.immediate(o,H.kazi[3]); u32(0xf8606800|(H.kazi[3]<<16)|(29<<5)|r) end
              M.yuva_sakla(r,M.yuva_ofset(f.dokum[id]))
            end
          end
          if hd and f.tanimda_sakla and f.tanimda_sakla[id] then
            ts_yaz[#ts_yaz+1]={hd,f.tanimda_sakla[id]}
          end
        end
      end
    end
    M.paralel(cift)
    if #ts_yaz>0 then M.yuva_sakla_toplu(ts_yaz) end
    M.duz_sira={}
    local tahmini=0
    for i,b in ipairs(f.duz) do
      M.duz_sira[b]=i
      if Y.sayac then tahmini=tahmini+5 end
      for _,id in ipairs(b.k) do
        local t=f.d[id]; local op=t.op
        if op=='ic' then tahmini=tahmini+600
        elseif op=='bkopya' or op=='bsifir' then tahmini=tahmini+((t.boy or 64)//8)+8
        elseif op=='phi' then tahmini=tahmini+0.5
        elseif op=='sabit' or op=='param' or t.kaynasik or t.remat then
        else tahmini=tahmini+2.0 end
      end
    end
    M.tbz_ok=(os.getenv('YB_TBZ')~='0') and tahmini<6400
    M.elenen={}
    if Y.bos_blok_ele then
      for i,b in ipairs(f.duz) do

        local t=#b.k>=1 and f.d[b.k[#b.k]]
        if t and #b.k>1 then
          if not Y.bos_phi_blok_ele then t=nil
          else for j=1,#b.k-1 do if f.d[b.k[j]].op~='phi' then t=nil; break end end end
        end
        if i>1 and t and t.op=='dal' and t.hedef~=b then
          local bos=true
          for _,id in ipairs(t.hedef.k) do
            local p=f.d[id]
            if p.op~='phi' then break end
            local kaynak
            for _,g in ipairs(p.girdi) do if g[1]==b then kaynak=g[2] end end
            if kaynak then
              local rp,rk=f.kayit[id],f.kayit[kaynak]
              local ayni_yuva=(not rp and not rk and f.dokum[id] and f.dokum[kaynak]==f.dokum[id])
              if (not (rp and rk and rp==rk) and not (not rp and not f.dokum[id]) and not ayni_yuva)
                 or (kaynak~=id and f.tanimda_sakla and f.tanimda_sakla[id]) then bos=false end
            end
          end
          if bos then M.elenen[b]=true end
        end
      end

      for b in pairs(M.elenen) do
        local x,n=b,0
        while x and M.elenen[x] and n<64 do x=f.d[x.k[#x.k]].hedef; n=n+1 end
        if n>=64 then M.elenen[b]=nil end
      end
    end
    for i,b in ipairs(f.duz) do
      if not M.elenen[b] then
        local j=i+1
        while f.duz[j] and M.elenen[f.duz[j]] do j=j+1 end
        M.blok_uret(b,M.hedef_coz(f.duz[j]) and f.duz[j] or nil)
      end
    end
    E.mark(f.bitis)
    kap(false)
  end

  return M
end

Y.kosul_cogalt_ok=os.getenv('YB_KOSUL_COGALT')~='0'
function Y.kosul_cogalt(f,kullanan)
  if not Y.kosul_cogalt_ok then return false end
  local degisti=false
  local liste={}
  for _,b in ipairs(f.bloklar) do liste[#liste+1]=b end
  for _,J in ipairs(liste) do
    local son=J.son and f.d[J.son]
    if son and son.op=='kosul' and J~=f.bloklar[1] and son.dogru~=son.yanlis and son.dogru~=J and son.yanlis~=J then
      local c=f.d[son.a]
      local p,kk
      if c.op=='phi' and c.blok==J then p=son.a
      elseif c.op=='kiyas' and c.blok==J and f.d[c.a] and f.d[c.a].op=='phi' and f.d[c.a].blok==J
             and f.d[c.b] and f.d[c.b].op=='sabit' and #(kullanan[son.a] or {})==1 then p=c.a; kk=c end
      local uygun=p~=nil
      if uygun then
        for _,id in ipairs(J.k) do
          local t=f.d[id]
          if t.op=='phi' then
            for _,u in ipairs(kullanan[id] or {}) do
              local ut=f.d[u]
              if not (ut.blok==J or (ut.op=='phi' and (ut.blok==son.dogru or ut.blok==son.yanlis))) then uygun=false end
            end
          elseif id~=J.son and id~=son.a then uygun=false end
        end
      end
      if uygun then
        local oncul={}
        for _,x in ipairs(J.oncul) do oncul[#oncul+1]=x end
        for _,P in ipairs(oncul) do
          local Ps=P.son and f.d[P.son]
          if Ps and Ps.op=='dal' and Ps.hedef==J and P~=J and #J.oncul>1 then
            local v
            for _,g in ipairs(f.d[p].girdi) do if g[1]==P then v=g[2] end end
            if v then
              local kosul_deger=v
              if kk then
                f.n=f.n+1
                local yeni={}
                for x,y in pairs(kk) do yeni[x]=y end
                yeni.id=f.n; yeni.blok=P; yeni.a=v; yeni.kaynasik=nil
                f.d[f.n]=yeni
                table.insert(P.k,#P.k,f.n)
                kosul_deger=f.n
              end
              for _,T in ipairs({son.dogru,son.yanlis}) do
                for _,id in ipairs(T.k) do
                  local tp=f.d[id]
                  if tp.op~='phi' then break end
                  local jv
                  for _,g in ipairs(tp.girdi) do if g[1]==J then jv=g[2] end end
                  local nv=jv
                  if jv and f.d[jv].op=='phi' and f.d[jv].blok==J then
                    nv=nil
                    for _,g in ipairs(f.d[jv].girdi) do if g[1]==P then nv=g[2] end end
                  end
                  tp.girdi[#tp.girdi+1]={P,nv}
                end
                T.oncul[#T.oncul+1]=P
              end
              Ps.op='kosul'; Ps.a=kosul_deger; Ps.dogru=son.dogru; Ps.yanlis=son.yanlis; Ps.hedef=nil
              P.ardil={son.dogru,son.yanlis}
              for i=#J.oncul,1,-1 do if J.oncul[i]==P then table.remove(J.oncul,i) end end
              for _,id in ipairs(J.k) do
                local jp=f.d[id]
                if jp.op=='phi' then
                  for i=#jp.girdi,1,-1 do if jp.girdi[i][1]==P then table.remove(jp.girdi,i) end end
                end
              end
              degisti=true
            end
          end
        end
      end
    end
  end
  return degisti
end

function Y.dal_atla(f)
  if not Y.dal_atla_ok then return false end
  local degisti=false
  local kullanan={}
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      local function s(x) if x then local l=kullanan[x] or {}; kullanan[x]=l; l[#l+1]=id end end
      if t.op=='phi' then for _,g in ipairs(t.girdi) do s(g[2]) end
      else s(t.a); s(t.b); s(t.c) end
      if t.args then for _,x in ipairs(t.args) do s(x) end end
      if t.dolayli then s(t.dolayli) end
    end
  end
  if Y.kosul_cogalt(f,kullanan) then return true end
  local function sabit(v) local t=f.d[v]; if t and t.op=='sabit' then return t.s end end
  local liste={}
  for _,b in ipairs(f.bloklar) do liste[#liste+1]=b end
  for _,J in ipairs(liste) do
    local son=J.son and f.d[J.son]
    if son and son.op=='kosul' and #J.oncul>=2 and J~=f.bloklar[1] and son.dogru~=son.yanlis then
      local c=f.d[son.a]
      local p,karar
      if c.op=='phi' and c.blok==J then
        p=son.a; karar=function(v) return v~=0 end
      elseif c.op=='kiyas' and c.blok==J and f.d[c.a] and f.d[c.a].op=='phi' and f.d[c.a].blok==J
             and sabit(c.b) and #(kullanan[son.a] or {})==1 then
        local k=sabit(c.b); local r=c.iliski
        if c.isaretsiz then
          local function uk(x,y) return (x~math.mininteger)<(y~math.mininteger) end
          karar=function(v) if r=='==' then return v==k elseif r=='!=' then return v~=k
            elseif r=='<' then return uk(v,k) elseif r=='>=' then return not uk(v,k)
            elseif r=='>' then return uk(k,v) else return not uk(k,v) end end
        else
          karar=function(v) if r=='==' then return v==k elseif r=='!=' then return v~=k
            elseif r=='<' then return v<k elseif r=='>=' then return v>=k
            elseif r=='>' then return v>k else return v<=k end end
        end
        p=c.a
      end
      local uygun=p~=nil
      if uygun then

        for _,id in ipairs(J.k) do
          local t=f.d[id]
          if t.op=='phi' then
            for _,u in ipairs(kullanan[id] or {}) do
              local ut=f.d[u]
              if not (ut.blok==J or (ut.op=='phi' and (ut.blok==son.dogru or ut.blok==son.yanlis))) then uygun=false end
            end
          elseif id~=J.son and id~=son.a then uygun=false end
        end
      end
      if uygun then
        local oncul={}
        for _,x in ipairs(J.oncul) do oncul[#oncul+1]=x end
        for _,B in ipairs(oncul) do
          local v
          for _,g in ipairs(f.d[p].girdi) do if g[1]==B then v=g[2] end end
          local k=v and sabit(v)
          local Bs=B.son and f.d[B.son]
          local vt=v and f.d[v]

          if not k and vt and (vt.op=='kiyas' or vt.op=='fkiyas') and Bs and Bs.op=='kosul'
             and Bs.a==v and Bs.dogru~=Bs.yanlis then
            if Bs.dogru==J then k=1 elseif Bs.yanlis==J then k=0 end
          end
          if not k and vt and vt.op=='kiyas' and vt.blok==B and #(kullanan[v] or {})==1 and Bs and Bs.op=='dal'
             and B~=J and Y.dal_atla_kiyas then

            local T1=karar(1) and son.dogru or son.yanlis
            local T0=karar(0) and son.dogru or son.yanlis
            local var1,var0=false,false
            for _,x in ipairs(B.ardil) do if x==T1 then var1=true end; if x==T0 then var0=true end end
            if T1~=T0 and not var1 and not var0 and T1~=J and T0~=J then
              for _,T in ipairs({T1,T0}) do
                for _,id in ipairs(T.k) do
                  local tp=f.d[id]
                  if tp.op~='phi' then break end
                  local jv
                  for _,g in ipairs(tp.girdi) do if g[1]==J then jv=g[2] end end
                  local nv=jv
                  if jv and f.d[jv].op=='phi' and f.d[jv].blok==J then
                    nv=nil
                    for _,g in ipairs(f.d[jv].girdi) do if g[1]==B then nv=g[2] end end
                  end
                  tp.girdi[#tp.girdi+1]={B,nv}
                end
                T.oncul[#T.oncul+1]=B
              end
              Bs.op='kosul'; Bs.a=v; Bs.dogru=T1; Bs.yanlis=T0; Bs.hedef=nil
              B.ardil={T1,T0}
              for i=#J.oncul,1,-1 do if J.oncul[i]==B then table.remove(J.oncul,i) end end
              for _,id in ipairs(J.k) do
                local jp=f.d[id]
                if jp.op=='phi' then
                  for i=#jp.girdi,1,-1 do if jp.girdi[i][1]==B then table.remove(jp.girdi,i) end end
                end
              end
              degisti=true
            end
          elseif k and Bs and B~=J and (Bs.op=='dal' or (Bs.op=='kosul' and Bs.dogru~=Bs.yanlis)) then
            local T=karar(k) and son.dogru or son.yanlis
            local zaten=false
            for _,x in ipairs(B.ardil) do if x==T then zaten=true end end
            if not zaten and T~=J then

              for _,id in ipairs(T.k) do
                local tp=f.d[id]
                if tp.op~='phi' then break end
                local jv
                for _,g in ipairs(tp.girdi) do if g[1]==J then jv=g[2] end end
                if jv==nil then jv=nil end
                local nv=jv
                if jv and f.d[jv].op=='phi' and f.d[jv].blok==J then
                  nv=nil
                  for _,g in ipairs(f.d[jv].girdi) do if g[1]==B then nv=g[2] end end
                end
                tp.girdi[#tp.girdi+1]={B,nv}
              end
              if Bs.op=='dal' then Bs.hedef=T
              else if Bs.dogru==J then Bs.dogru=T else Bs.yanlis=T end end
              for i,x in ipairs(B.ardil) do if x==J then B.ardil[i]=T end end
              T.oncul[#T.oncul+1]=B
              for i=#J.oncul,1,-1 do if J.oncul[i]==B then table.remove(J.oncul,i) end end
              for _,id in ipairs(J.k) do
                local jp=f.d[id]
                if jp.op=='phi' then
                  for i=#jp.girdi,1,-1 do if jp.girdi[i][1]==B then table.remove(jp.girdi,i) end end
                end
              end
              degisti=true
            end
          end
        end
        if #J.oncul==0 then

          for _,S in ipairs(J.ardil) do
            for i=#S.oncul,1,-1 do if S.oncul[i]==J then table.remove(S.oncul,i) end end
            for _,id in ipairs(S.k) do
              local sp=f.d[id]
              if sp.op~='phi' then break end
              for i=#sp.girdi,1,-1 do if sp.girdi[i][1]==J then table.remove(sp.girdi,i) end end
            end
          end
          J.ardil={}; J.sira=nil
          local y={}
          for _,b in ipairs(f.bloklar) do if b~=J then y[#y+1]=b end end
          f.bloklar=y
        end
      end
    end
  end
  return degisti
end

Y.dal_atla_ok=os.getenv('YB_DAL_ATLA')~='0'
Y.cfg_ok=os.getenv('YB_CFG')~='0'

function Y.cfg_sadelestir(f)
  if not Y.cfg_ok then return false end
  if os.getenv('YB_CFG_FONK') and not (os.getenv('YB_CFG_FONK')):find('|'..f.ad..'|',1,true) then return false end
  local degisti=false
  local giris=f.bloklar[1]

  for _,B in ipairs(f.bloklar) do
    local t=B.son and f.d[B.son]
    if t and t.op=='kosul' and f.d[t.a] and f.d[t.a].op=='sabit' then
      local T=(f.d[t.a].s~=0) and t.dogru or t.yanlis
      local D=(T==t.dogru) and t.yanlis or t.dogru
      t.op='dal'; t.hedef=T; t.a=nil; t.dogru=nil; t.yanlis=nil
      if D~=T then
        for i=#D.oncul,1,-1 do if D.oncul[i]==B then table.remove(D.oncul,i); break end end
        for _,id in ipairs(D.k) do
          local p=f.d[id]
          if p.op~='phi' then break end
          for i=#p.girdi,1,-1 do if p.girdi[i][1]==B then table.remove(p.girdi,i); break end end
        end
        B.ardil={T}
      else
        B.ardil={T}

        local n=0
        for i=#T.oncul,1,-1 do if T.oncul[i]==B then n=n+1; if n>1 then table.remove(T.oncul,i) end end end
      end
      degisti=true
    end
  end
  local function phi_girdi_degistir(S,eski,yeni_b)
    for _,id in ipairs(S.k) do
      local p=f.d[id]
      if p.op~='phi' then break end
      for _,g in ipairs(p.girdi) do if g[1]==eski then g[1]=yeni_b end end
    end
  end

  local ilerle=true
  while ilerle do
    ilerle=false
    for _,B in ipairs(f.bloklar) do
      local t=B.son and f.d[B.son]
      if t and t.op=='dal' then
        local S=t.hedef
        if S~=B and S~=giris and #S.oncul==1 and S.oncul[1]==B and S.son then

          local yk={}
          for i=1,#B.k-1 do yk[#yk+1]=B.k[i] end
          for _,id in ipairs(S.k) do
            local x=f.d[id]
            if x.op=='phi' then
              local v
              for _,g in ipairs(x.girdi) do if g[1]==B then v=g[2] end end
              x.op='kopya'; x.a=v; x.girdi=nil
            end
            x.blok=B; yk[#yk+1]=id
          end
          B.k=yk; B.son=S.son; B.ardil=S.ardil
          for _,X in ipairs(S.ardil) do
            for i,o in ipairs(X.oncul) do if o==S then X.oncul[i]=B end end
            phi_girdi_degistir(X,S,B)
          end
          S.oncul={}; S.ardil={}; S.k={}; S.son=nil; S.sira=nil; S.olu=true
          local y={}
          for _,b in ipairs(f.bloklar) do if b~=S then y[#y+1]=b end end
          f.bloklar=y
          degisti=true; ilerle=true
          break
        end
      end
    end
  end

  local liste={}
  for _,b in ipairs(f.bloklar) do liste[#liste+1]=b end
  for _,E in ipairs(liste) do
    local t=E.son and f.d[E.son]
    if E~=giris and #E.k==1 and t and t.op=='dal' and t.hedef~=E and not E.on_blok then
      local T=t.hedef
      local oncul={}
      for _,x in ipairs(E.oncul) do oncul[#oncul+1]=x end
      for _,P in ipairs(oncul) do
        local Ps=P.son and f.d[P.son]
        local zaten=false
        for _,x in ipairs(P.ardil) do if x==T then zaten=true end end
        if Ps and not zaten and P~=E and (Ps.op=='dal' or (Ps.op=='kosul' and Ps.dogru~=Ps.yanlis)) then
          for _,id in ipairs(T.k) do
            local tp=f.d[id]
            if tp.op~='phi' then break end
            local v
            for _,g in ipairs(tp.girdi) do if g[1]==E then v=g[2] end end
            tp.girdi[#tp.girdi+1]={P,v}
          end
          if Ps.op=='dal' then Ps.hedef=T
          elseif Ps.dogru==E then Ps.dogru=T else Ps.yanlis=T end
          for i,x in ipairs(P.ardil) do if x==E then P.ardil[i]=T end end
          T.oncul[#T.oncul+1]=P
          for i=#E.oncul,1,-1 do if E.oncul[i]==P then table.remove(E.oncul,i) end end
          degisti=true
        end
      end
      if #E.oncul==0 then
        for i=#T.oncul,1,-1 do if T.oncul[i]==E then table.remove(T.oncul,i) end end
        for _,id in ipairs(T.k) do
          local tp=f.d[id]
          if tp.op~='phi' then break end
          for i=#tp.girdi,1,-1 do if tp.girdi[i][1]==E then table.remove(tp.girdi,i) end end
        end
        E.ardil={}; E.sira=nil
        local y={}
        for _,b in ipairs(f.bloklar) do if b~=E then y[#y+1]=b end end
        f.bloklar=y
      end
    end
  end
  return degisti
end
Y.dal_atla_kiyas=os.getenv('YB_DAL_ATLA_KIYAS')~='0'

Y.birlesim_ok=os.getenv('YB_BIRLESIM')~='0'
function Y.birlesim_duzlestir(f)
  if not Y.birlesim_ok then return false end
  local degisti=false
  for tur=1,8 do
    Y.sirala(f); Y.baskinlik(f)
    local kullanim={}
    local function say(x) if x then kullanim[x]=(kullanim[x] or 0)+1 end end
    for _,b in ipairs(f.bloklar) do
      for _,id in ipairs(b.k) do
        local t=f.d[id]
        if t.op=='phi' then for _,g in ipairs(t.girdi) do say(g[2]) end
        else
          say(t.a); say(t.b); say(t.c); say(t.dolayli)
          if t.args then for _,x in ipairs(t.args) do say(x) end end
        end
      end
    end
    local bu=false
    for _,B in ipairs(f.duz) do
      local son=f.d[B.son]
      local S=son and son.op=='dal' and son.hedef
      local uygun=S and S~=B and B~=f.duz[1] and #B.oncul>0 and #S.oncul>1
      if uygun then
        for j=1,#B.k-1 do if f.d[B.k[j]].op~='phi' then uygun=false; break end end
      end
      if uygun then
        for _,o in ipairs(S.oncul) do if Y.baskin_mi(f,S,o) then uygun=false end end
        for _,o in ipairs(B.oncul) do
          if o==B or o==S then uygun=false end
          for _,x in ipairs(o.ardil) do if x==S then uygun=false end end
          local ot=f.d[o.son]
          if not ot or (ot.op~='dal' and ot.op~='kosul') then uygun=false end
          if ot and ot.op=='kosul' and ot.dogru==B and ot.yanlis==B then uygun=false end
        end
      end
      local Bphi={}
      if uygun then
        for j=1,#B.k-1 do Bphi[B.k[j]]=0 end

        for _,id in ipairs(S.k) do
          local q=f.d[id]
          if q.op~='phi' then break end
          for _,g in ipairs(q.girdi) do
            if Bphi[g[2]] then
              if g[1]==B then Bphi[g[2]]=Bphi[g[2]]+1 else uygun=false end
            end
          end
        end
        for id,n in pairs(Bphi) do if (kullanim[id] or 0)~=n then uygun=false end end
      end
      if uygun then

        for _,id in ipairs(S.k) do
          local q=f.d[id]
          if q.op~='phi' then break end
          local yeni={}
          for _,g in ipairs(q.girdi) do
            if g[1]==B then
              local v=g[2]
              for _,o in ipairs(B.oncul) do
                local w=v
                if Bphi[v] then
                  local p=f.d[v]; w=nil
                  for _,h in ipairs(p.girdi) do if h[1]==o then w=h[2] end end
                end
                yeni[#yeni+1]={o,w}
              end
            else yeni[#yeni+1]=g end
          end
          q.girdi=yeni
        end

        local so={}
        for _,o in ipairs(S.oncul) do if o~=B then so[#so+1]=o end end
        for _,o in ipairs(B.oncul) do
          so[#so+1]=o
          for i,x in ipairs(o.ardil) do if x==B then o.ardil[i]=S end end
          local ot=f.d[o.son]
          if ot.op=='dal' then ot.hedef=S
          else
            if ot.dogru==B then ot.dogru=S end
            if ot.yanlis==B then ot.yanlis=S end
          end
        end
        S.oncul=so
        B.oncul={}; B.ardil={}
        bu=true; degisti=true
        break
      end
    end
    if not bu then break end
  end
  if degisti then
    local y={}
    for _,b in ipairs(f.bloklar) do if #b.oncul>0 or b==f.bloklar[1] then y[#y+1]=b end end
    f.bloklar=y
    Y.sirala(f); Y.baskinlik(f)
  end
  return degisti
end

Y.kuyruk_siniri=tonumber(os.getenv('YB_KUYRUK') or '4')
local kuyruk_yasak={cagri=1,ic=1,atomik=1,bekle=1,tuzak=1,don=1,bkopya=1,bsifir=1,kosul=1,dal=1}
function Y.kuyruk_cogalt(f)
  if Y.kuyruk_siniri<=0 then return false end
  Y.sirala(f); Y.baskinlik(f)
  local kullanan={}
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      local function sy(x) if x then local l=kullanan[x] or {}; kullanan[x]=l; l[#l+1]=id end end
      if t.op=='phi' then for _,g in ipairs(t.girdi) do sy(g[2]) end
      else sy(t.a); sy(t.b); sy(t.c) end
      if t.args then for _,x in ipairs(t.args) do sy(x) end end
      if t.dolayli then sy(t.dolayli) end
    end
  end
  local degisti=false
  local liste={}
  for _,b in ipairs(f.duz) do liste[#liste+1]=b end
  for _,J in ipairs(liste) do
    local son=J.son and f.d[J.son]
    local X=son and son.op=='dal' and son.hedef
    local uygun=X and X~=J and J~=f.duz[1] and #J.oncul>1 and #J.oncul<=8
    local govde={}
    if uygun then
      for _,id in ipairs(J.k) do
        local t=f.d[id]
        if t.op~='phi' and id~=J.son then
          if kuyruk_yasak[t.op] or t.op=='phi' then uygun=false end
          govde[#govde+1]=id
        end
      end
      if #govde>Y.kuyruk_siniri then uygun=false end
    end
    if uygun then
      for _,o in ipairs(J.oncul) do if Y.baskin_mi(f,J,o) then uygun=false end end
      for _,id in ipairs(J.k) do
        for _,u in ipairs(kullanan[id] or {}) do
          local ut=f.d[u]
          if ut.blok~=J then
            if not (ut.op=='phi' and ut.blok==X) then uygun=false
            else

              for _,g in ipairs(ut.girdi) do if g[2]==id and g[1]~=J then uygun=false end end
            end
          end
        end
      end
    end
    if uygun then
      local oncul={}
      for _,P in ipairs(J.oncul) do oncul[#oncul+1]=P end
      for _,P in ipairs(oncul) do
        local Ps=P.son and f.d[P.son]
        local zaten=false
        for _,x in ipairs(P.ardil) do if x==X then zaten=true end end
        if Ps and Ps.op=='dal' and Ps.hedef==J and P~=J and P~=X and not zaten and #J.oncul>1 then
          local es={}
          for _,id in ipairs(J.k) do
            local t=f.d[id]
            if t.op~='phi' then break end
            for _,g in ipairs(t.girdi) do if g[1]==P then es[id]=g[2] end end
          end
          local function m(x) if x==nil then return nil end; local y=es[x]; if y~=nil then return y end; return x end
          for _,id in ipairs(govde) do
            local t=f.d[id]
            f.n=f.n+1
            local y={}
            for k,v in pairs(t) do y[k]=v end
            y.id=f.n; y.blok=P
            y.a=m(t.a); y.b=m(t.b); y.c=m(t.c); y.dolayli=m(t.dolayli)
            if t.args then y.args={}; for i,x in ipairs(t.args) do y.args[i]=m(x) end end
            f.d[f.n]=y
            table.insert(P.k,#P.k,f.n)
            es[id]=f.n
          end
          for _,id in ipairs(X.k) do
            local q=f.d[id]
            if q.op~='phi' then break end
            local jv
            for _,g in ipairs(q.girdi) do if g[1]==J then jv=g[2] end end
            q.girdi[#q.girdi+1]={P,m(jv)}
          end
          X.oncul[#X.oncul+1]=P
          Ps.hedef=X
          for i,x in ipairs(P.ardil) do if x==J then P.ardil[i]=X end end
          for i=#J.oncul,1,-1 do if J.oncul[i]==P then table.remove(J.oncul,i) end end
          for _,id in ipairs(J.k) do
            local jp=f.d[id]
            if jp.op~='phi' then break end
            for i=#jp.girdi,1,-1 do if jp.girdi[i][1]==P then table.remove(jp.girdi,i) end end
          end
          degisti=true
        end
      end
    end
  end
  if degisti then Y.sirala(f); Y.baskinlik(f) end
  return degisti
end

function Y.kenar_bol(f)
  local liste={}
  for _,b in ipairs(f.bloklar) do liste[#liste+1]=b end
  for _,b in ipairs(liste) do
    local t=f.d[b.son]
    if t and t.op=='kosul' then
      for _,alan in ipairs({'dogru','yanlis'}) do
        local s=t[alan]
        if #s.oncul>1 then
          local n=Y.blok(f); n.muhurlu=true
          Y.ek(f,n,{op='dal',hedef=s}); n.bitti=true; n.son=n.k[1]
          n.oncul={b}; n.ardil={s}
          for i,x in ipairs(b.ardil) do if x==s then b.ardil[i]=n end end
          for i,x in ipairs(s.oncul) do if x==b then s.oncul[i]=n end end
          for _,id in ipairs(s.k) do
            local p=f.d[id]
            if p.op~='phi' then break end
            for _,g in ipairs(p.girdi) do if g[1]==b then g[1]=n end end
          end
          t[alan]=n
        end
      end
    end
  end
end

function Y.dongu_derinligi(f)
  local derin={}
  for _,b in ipairs(f.duz) do derin[b.no]=0 end
  local bas,dongular={},Y.dongular(f)
  for _,dg in ipairs(dongular) do
    bas[dg.bas.no]=true
    for _,b in ipairs(dg.sira) do derin[b.no]=derin[b.no]+1 end
  end

  local ic={}
  for _,dg in ipairs(dongular) do
    local ickte=false
    for _,b in ipairs(dg.sira) do
      if bas[b.no] and b~=dg.bas then ickte=true end
    end
    if not ickte then ic[dg.bas.no]=true end
  end
  return derin,bas,ic
end

function Y.hiza_iste(f,E,b,H)
  if not H.x64 and os.getenv('YB_HIZA_ARM')~='1' then return end
  if not (f.dongu_ic and f.dongu_ic[b.no]) then return end
  if f.profil and (f.profil[b.no] or 0)==0 then return end

  local n=tonumber(os.getenv('YB_HIZA_N') or '') or 64
  local ust=tonumber(os.getenv('YB_HIZA_UST') or '') or 16
  if n>1 and E.hiza then E.hiza(n,ust) end
end

Y.dal_tahmin_ok=os.getenv('YB_DAL_TAHMIN')~='0'
Y.bit_tahmin=tonumber(os.getenv('YB_BIT_TAHMIN') or '0')

function Y.dal_tahmin(f,b,sc)
  local t=f.d[b.son]
  if not t or t.op~='kosul' then return 0 end
  local p=0
  local k=f.d[t.a]
  if k and k.op=='kiyas' then
    local sag=f.d[k.b]; local sol=f.d[k.a]
    local sifir=sag and sag.op=='sabit' and sag.s==0

    local bit_sina=sifir and sol and sol.op=='ve'
    if bit_sina and Y.bit_tahmin~=0 then

      if k.iliski=='!=' then p=-Y.bit_tahmin elseif k.iliski=='==' then p=Y.bit_tahmin end
    end
    if not bit_sina then
      if k.iliski=='==' then p=-1
      elseif k.iliski=='!=' then p=1
      elseif sifir and not k.isaretsiz and (k.iliski=='<' or k.iliski=='<=') then p=-1
      elseif sifir and not k.isaretsiz and (k.iliski=='>=' or k.iliski=='>') then p=1 end
    end
  end
  local e=(sc==t.dogru) and p or -p
  local diger=(sc==t.dogru) and t.yanlis or t.dogru
  local function cagrili(x)
    if #x.oncul~=1 then return false end
    for _,id in ipairs(x.k) do local o=f.d[id].op; if o=='cagri' then return true end end
    return false
  end
  local c=0
  if cagrili(sc) and not cagrili(diger) then c=-1 elseif cagrili(diger) and not cagrili(sc) then c=1 end
  return 0.5*e+0.25*c
end

function Y.yerlesim(f,H)
  local derin,dongu_bas,dongu_ic=Y.dongu_derinligi(f)
  f.dongu_derin=derin
  f.dongu_bas=dongu_bas
  f.dongu_ic=dongu_ic
  if #f.duz<4 then return end
  local soguk={}
  for _,b in ipairs(f.duz) do
    local t=b.son and f.d[b.son]
    if t and t.op=='tuzak' then soguk[b.no]=true end
  end
  local prof_ok=f.profil and Y.profil_yerlesim

  local function sicaklik(b,sc)
    if prof_ok then
      local pb=f.profil[b.no]
      local ps=f.profil[sc.no]
      if pb and ps then
        local t=b.son and f.d[b.son]
        if t and t.op=='kosul' and t.dogru~=t.yanlis then
          local diger=(sc==t.dogru) and t.yanlis or t.dogru
          local pd=f.profil[diger.no]

          if #sc.oncul==1 then return ps
          elseif pd and #diger.oncul==1 then return math.max(0,pb-pd)
          else return math.min(pb,ps)/math.max(1,#sc.oncul) end
        end
        return math.min(pb,ps)
      end
    end
    if soguk[sc.no] then return 0 end
    if derin[sc.no]<derin[b.no] then return 1 end
    if Y.baskin_mi(f,sc,b) then return 3 end
    return 2+(Y.dal_tahmin_ok and Y.dal_tahmin(f,b,sc) or 0)
  end
  local x64_zincir=os.getenv('YB_ZINCIR_X64')=='1'
  if not (prof_ok and Y.zincir_yerlesim and (not (H and H.x64) or x64_zincir)) then
    Y.sirala(f,sicaklik)
    Y.baskinlik(f)
    if f.profil and Y.soguk_sona_ok then
      local sicak,soguk_l={},{}
      for i,b in ipairs(f.duz) do
        if i>1 and f.profil[b.no]==0 then soguk_l[#soguk_l+1]=b else sicak[#sicak+1]=b end
      end
      for _,b in ipairs(soguk_l) do sicak[#sicak+1]=b end
      f.duz=sicak
    end
    return
  end

  local giris=f.duz[1]
  local bw={}
  if prof_ok then
    for _,b in ipairs(f.duz) do bw[b]=f.profil[b.no] or 0 end
  else
    local sf=Y.statik_frekans(f)
    for _,b in ipairs(f.duz) do
      bw[b]=soguk[b.no] and 0 or ((sf[b] or 1e-4)*(1+(derin[b.no] or 0)))
    end
  end

  local tier={}
  local giris_w=prof_ok and (bw[giris] or 0) or 0
  local esik=Y.soguk_esik or 0
  for _,b in ipairs(f.duz) do
    if b==giris then tier[b]=0
    elseif soguk[b.no] then tier[b]=2
    elseif prof_ok and Y.soguk_sona_ok then
      local c=bw[b]
      if c==0 then tier[b]=2
      elseif giris_w>0 and esik>0 and c<giris_w*esik then tier[b]=1
      else tier[b]=0 end
    else
      tier[b]=0
    end
  end

  for _,b in ipairs(f.duz) do
    local tb=tier[b]
    if tb<2 then
      local d=f.idom and f.idom[b.no]
      local adim=0
      while d and d~=b and adim<512 do
        if tier[d]>tb then tier[d]=tb else break end
        local nd=f.idom[d.no]
        if nd==d then break end
        d=nd; adim=adim+1
      end
    end
  end

  local dongular=Y.dongular(f)
  local blok_dongu={}
  for _,b in ipairs(f.duz) do blok_dongu[b]={} end
  for _,dg in ipairs(dongular) do
    for _,b in ipairs(dg.sira) do
      local bd=blok_dongu[b]
      bd[#bd+1]=dg
    end
  end
  local yerl,duz_yeni={},{}
  local function hazir_mi(b)
    if yerl[b] then return false end
    if b==giris then return true end
    local d=f.idom and f.idom[b.no]
    return not d or d==b or yerl[d]==true
  end
  local function sec_ardil(cur,t)
    local en,en_w,en_d,en_bw=nil,-1,-1,-1
    for _,s in ipairs(cur.ardil) do
      if tier[s]==t and hazir_mi(s) then
        local w=sicaklik(cur,s)

        local calinma=false
        if #s.oncul>=2 then
          for _,p in ipairs(s.oncul) do
            if p~=cur and not yerl[p] and tier[p]==t and not Y.baskin_mi(f,s,p) then
              if sicaklik(p,s)>w*1.5 then calinma=true; break end
            end
          end
        end
        if not calinma then
          local sd=(derin[s.no] or 0)>=(derin[cur.no] or 0) and 1 or 0
          local sbw=bw[s] or 0
          local iyi=false
          if not en then iyi=true
          elseif w~=en_w then iyi=w>en_w
          elseif sd~=en_d then iyi=sd>en_d
          elseif sbw~=en_bw then iyi=sbw>en_bw
          else iyi=s.sira<en.sira end
          if iyi then en,en_w,en_d,en_bw=s,w,sd,sbw end
        end
      end
    end
    return en
  end
  local function sonraki_tohum(son_cur,t)

    if son_cur then
      for _,dg in ipairs(blok_dongu[son_cur]) do
        local en,en_bw=nil,-1
        for _,b in ipairs(dg.sira) do
          if tier[b]==t and hazir_mi(b) then
            local w=bw[b] or 0
            if not en or w>en_bw or (w==en_bw and b.sira<en.sira) then en,en_bw=b,w end
          end
        end
        if en then return en end
      end
    end
    local en,en_bw=nil,-1
    for _,b in ipairs(f.duz) do
      if tier[b]==t and hazir_mi(b) then
        local w=bw[b] or 0
        if not en or w>en_bw or (w==en_bw and b.sira<en.sira) then en,en_bw=b,w end
      end
    end
    return en
  end
  for t=0,2 do
    local cur=(t==0 and not yerl[giris]) and giris or sonraki_tohum(nil,t)
    while cur do
      while cur do
        yerl[cur]=true
        duz_yeni[#duz_yeni+1]=cur
        local nxt=sec_ardil(cur,t)
        if not nxt then
          cur=sonraki_tohum(cur,t)
          break
        end
        cur=nxt
      end
    end

    for _,b in ipairs(f.duz) do
      if tier[b]==t and not yerl[b] then yerl[b]=true; duz_yeni[#duz_yeni+1]=b end
    end
  end
  f.duz=duz_yeni
end

function Y.cerceve_sec(f,H)
  f.rsp_cerceve=false
  if not H.x64 then return H end
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op=='ic' and not (Y.x64_ic_hizli and Y.x64_dilim[t.ad]) and not (H.ic_bozan and H.ic_bozan[t.ad]) then return H end
    end
  end
  f.rsp_cerceve=true
  local H2={}
  for k,v in pairs(H) do H2[k]=v end
  H2.kalici={}
  for _,r in ipairs(H.kalici) do H2.kalici[#H2.kalici+1]=r end
  H2.kalici[#H2.kalici+1]=5
  H2.kalici_kume={}
  for _,r in ipairs(H2.kalici) do H2.kalici_kume[r]=true end
  return H2
end

function Y.derle(fn,E,H)
  local f=fn.ir
  Y.phi_temizle(f)
  Y.kopyalari_coz(f)
  Y.olu_ele(f)
  if (E.opt or 2)>0 then
    Y.sirala(f)
    Y.baskinlik(f)
    for tur=1,4 do
      Y.konumla(f)
      local d1=Y.katla(f); Y.kopyalari_coz(f)
      local d2=Y.gvn(f);   Y.kopyalari_coz(f)
      local d3=Y.genislet_ele(f); Y.kopyalari_coz(f)
      local d4=Y.yeniden_dagit(f); Y.kopyalari_coz(f)
      local d5=Y.yuk_ele(f); Y.kopyalari_coz(f)
      local d6=Y.phi_temizle(f); Y.kopyalari_coz(f)
      local d9=Y.bolme_indir(f); if d9 then Y.kopyalari_coz(f) end
      Y.olu_ele(f)
      local d8=Y.cfg_sadelestir(f)
      if d8 then Y.kopyalari_coz(f); Y.phi_temizle(f); Y.kopyalari_coz(f); Y.olu_ele(f); Y.sirala(f); Y.baskinlik(f) end
      local d7=Y.dal_atla(f)
      d7=d7 or d8
      if d7 then
        Y.phi_temizle(f); Y.kopyalari_coz(f); Y.olu_ele(f)
        Y.sirala(f); Y.baskinlik(f)
      end
      if not (d1 or d2 or d3 or d4 or d5 or d6 or d7 or d9) then break end
    end
    if Y.kosul_donustur(f) then
      Y.kopyalari_coz(f); Y.olu_ele(f)
      Y.sirala(f); Y.baskinlik(f)
      for tur=1,2 do
        Y.konumla(f)
        local a1=Y.katla(f); Y.kopyalari_coz(f)
        local a2=Y.gvn(f); Y.kopyalari_coz(f)
        Y.olu_ele(f)
        if not (a1 or a2) then break end
      end
    end
    Y.bellek_indir(f,H)
    Y.adres_katla(f,H)
    Y.olu_ele(f)
    if Y.bellek_terfi(f) then Y.kopyalari_coz(f); Y.phi_temizle(f); Y.kopyalari_coz(f); Y.olu_ele(f) end
    Y.licm(f)
    Y.olu_ele(f)

    Y.konumla(f)
    local g1=Y.gvn(f); if g1 then Y.kopyalari_coz(f) end
    local g2=Y.yuk_ele(f); if g2 then Y.kopyalari_coz(f) end
    if g1 or g2 then Y.olu_ele(f) end
  end
  if os.getenv('YB_SONDOKUM')==f.ad then io.stderr:write(Y.dokum(f),'\n') end
  H=Y.cerceve_sec(f,H)
  if (E.opt or 2)>0 then
    local bd=Y.birlesim_duzlestir(f)
    if bd then Y.kopyalari_coz(f); Y.olu_ele(f) end
    local kc=Y.kuyruk_cogalt(f)
    if kc then
      Y.kopyalari_coz(f); Y.phi_temizle(f); Y.kopyalari_coz(f)
      if Y.katla(f) then Y.kopyalari_coz(f) end
      if Y.cfg_sadelestir(f) then Y.kopyalari_coz(f); Y.phi_temizle(f); Y.kopyalari_coz(f) end
      Y.olu_ele(f)
    end
  end
  Y.kenar_bol(f)
  Y.sirala(f)

  f.profil_imza=#f.duz..':'..f.n
  if Y.sayac then Y.sayac.imza=Y.sayac.imza or {}; Y.sayac.imza[f.ad]=f.profil_imza end
  f.profil=nil
  if Y.profil and Y.profil[f.ad] and Y.profil[f.ad].imza==f.profil_imza then f.profil=Y.profil[f.ad].b end
  if (E.opt or 2)>0 then Y.baskinlik(f); Y.yerlesim(f,H) end
  if (E.opt or 2)>0 then Y.kiyas_cogalt(f,H) end
  Y.kullanim(f)
  Y.kaynastir(f,H)
  Y.yuk_kaynastir(f,H)
  Y.genel_kaynastir(f,H,E)
  Y.arm_birlestir(f,H)
  Y.x64_birlestir(f,H)
  Y.konumla(f)
  Y.canlilik(f)
  Y.araliklar(f,H)

  for _,b in ipairs(f.duz) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op=='ic' and H.x64 and not (H.ic_bozan and H.ic_bozan[t.ad]) and not (Y.x64_ic_hizli and Y.x64_dilim[t.ad]) then
        t.yuvalar={}
        for i=1,#t.args do
          f.yuva=(f.yuva+7)//8*8
          t.yuvalar[i]=f.yuva; f.yuva=f.yuva+8
        end
      end
    end
  end
  if (E.opt or 2)>0 then Y.sabit_kayitlari(f,H,E) end
  Y.kullanim(f)
  f.dokum_agirlikli=(E.opt or 2)>0
  Y.tahsis(f,H)
  local M=(H.x64 and Y.X64 or Y.ARM).yeni(f,E,H)
  M.uret()
  return f
end

function Y.arm_hedef(neon)
  local H={ucucu={0,1,2,3,4,5,6,7,8,9,10,11,12,13,14},
           kalici={19,20,21,22,23,24,25,26,27,28},
           abi={0,1,2,3,4,5,6,7},
           kazi={15,16,17},kalici_kume={},genel_katlama=os.getenv('YB_GENEL')~='0',cagri_kaydet=os.getenv('YB_CAGRI_KAYDET')~='0',remat_adres=os.getenv('YB_REMAT')~='0',blok_bellek_genis=tonumber(os.getenv('YB_BLOK_GENIS') or '1024'),arm_birlestir=os.getenv('YB_BIRLESTIR')~='0',
           bozan_kume={atomik={12,13,14}},bozan_kullanim={atomik=1},
           blok_bellek=true}

  if os.getenv('YB_IC_BOZAN')~='0' then
    local az={0,1,2,3,4,5}
    local az6={0,1,2,3,4,5,6}
    H.ic_bozan={['vektör_topla_i32']=az,['vektör_topla_i16']=az,['vektör_çıkar_i16']=az,
                ['vektör_enbüyük_i16']=az,['vektör_topla_i16_i32']=az,
                ['vektör_topla_i8_i16']=az,['vektör_çıkar_i8_i16']=az,
                ['kırp_çift_i32_u8']=az6,['çarp_kırp_i16_u8']=az6}
    if neon then
      local az7={0,1,2,3,4,5,6,7}
      H.ic_bozan['nokta_u8_i8_i32']=az
      H.ic_bozan['vektör_topla_çıkar_i16']=az7
      H.ic_bozan['vektör_topla_çıkar_i32']=az7
      H.ic_bozan['indis4_u8']={0,1,2,3,4,5,6,7,8}
      H.ic_bozan['çarp_kırp_indis4_i16_u8']={0,1,2,3,4,5,6,7,8,9,10}
    end
  end
  for _,r in ipairs(H.kalici) do H.kalici_kume[r]=true end
  return H
end

function Y.baskinlik(f)
  local d=f.duz
  local idom={}
  idom[d[1].no]=d[1]
  local function kesis(a,b)
    while a~=b do
      while a.sira>b.sira do a=idom[a.no] end
      while b.sira>a.sira do b=idom[b.no] end
    end
    return a
  end
  local degisti=true
  while degisti do
    degisti=false
    for i=2,#d do
      local b=d[i]
      local yeni=nil
      for _,o in ipairs(b.oncul) do
        if idom[o.no] then
          yeni=yeni and kesis(yeni,o) or o
        end
      end
      if yeni and idom[b.no]~=yeni then idom[b.no]=yeni; degisti=true end
    end
  end
  f.idom=idom

  local cocuk,derinlik,giris,cikis={},{},{},{}
  for _,b in ipairs(d) do cocuk[b.no]={} end
  for i=2,#d do
    local b=d[i]; local p=idom[b.no]
    if p then local c=cocuk[p.no]; c[#c+1]=b end
  end
  local sayac=0
  local yigin={{d[1],0}}
  derinlik[d[1].no]=0
  while #yigin>0 do
    local e=yigin[#yigin]; local b=e[1]
    if e[2]==0 then sayac=sayac+1; giris[b.no]=sayac end
    e[2]=e[2]+1
    local c=cocuk[b.no][e[2]]
    if c then
      derinlik[c.no]=derinlik[b.no]+1; yigin[#yigin+1]={c,0}
    else cikis[b.no]=sayac; yigin[#yigin]=nil end
  end
  f.dom_cocuk=cocuk; f.dom_derinlik=derinlik
  f.dom_giris=giris; f.dom_cikis=cikis
end

function Y.baskin_mi(f,a,b)
  if a==b then return true end
  local ga,gb=f.dom_giris[a.no],f.dom_giris[b.no]
  if ga and gb then return ga<=gb and gb<=f.dom_cikis[a.no] end
  local x=b
  local g=0
  while x and x~=f.duz[1] do
    x=f.idom[x.no]
    if x==a then return true end
    g=g+1; if g>#f.duz then return false end
  end
  return a==f.duz[1]
end

function Y.deger_baskin(f,tanim_id,kullanim_id)
  local a=f.d[tanim_id]; local b=f.d[kullanim_id]
  if a.blok==b.blok then return (a.konum or 0)<(b.konum or 0) end
  return Y.baskin_mi(f,a.blok,b.blok)
end

local function imza(t,f)
  local p={t.op}
  local function e(x) p[#p+1]=tostring(x) end
  e(t.a or '-'); e(t.b or '-'); e(t.c or '-')
  e(t.iliski or '-'); e(t.isaretsiz and 'u' or 's'); e(t.bit or '-')
  e(t.isaretli and 'i' or '-'); e(t.ad or t.dis or '-')
  e(t.g and t.g.name or '-'); e(t.ofset or '-'); e(t.sinif or '-')
  e(t.ft or '-'); e(t.kf or '-'); e(t.hf or '-'); e(t.s or '-'); e(t.sira or '-')
  return table.concat(p,'|')
end

function Y.mantiksal_mi(f,id,derin)
  local t=f.d[id]
  if not t or derin>6 then return false end
  if t.op=='kiyas' or t.op=='fkiyas' then return true end
  if t.op=='sabit' then return t.s==0 or t.s==1 end
  if t.op=='phi' and derin<3 then
    for _,g in ipairs(t.girdi) do if g[2]==id or not Y.mantiksal_mi(f,g[2],derin+2) then return false end end
    return #t.girdi>0
  end
  if t.op=='ve' then return Y.mantiksal_mi(f,t.a,derin+1) or Y.mantiksal_mi(f,t.b,derin+1) end
  if t.op=='veya' or t.op=='xor' or t.op=='sec' then
    local x,y=t.a,t.b
    if t.op=='sec' then x,y=t.b,t.c end
    return Y.mantiksal_mi(f,x,derin+1) and Y.mantiksal_mi(f,y,derin+1)
  end
  return false
end

function Y.katla(f)
  local degisti=false
  Y.kullanim(f)
  local function sb(id) local t=f.d[id]; if t and t.op=='sabit' then return t.s end end
  for _,b in ipairs(f.bloklar) do
    local anlik={}
    for i,id in ipairs(b.k) do anlik[i]=id end
    for _,id in ipairs(anlik) do
      local t=f.d[id]
      local op=t.op

      if (op=='topla' or op=='carp' or op=='ve' or op=='veya' or op=='xor')
         and t.a and t.b then
        local ta=f.d[t.a]
        if ta.op=='sabit' and f.d[t.b].op~='sabit' then t.a,t.b=t.b,t.a end
      end
      local x,y=t.a and sb(t.a),t.b and sb(t.b)
      local yeni
      if op=='topla' then
        if x and y then yeni=x+y
        elseif y==0 then yeni='kopya' end
        if x==0 and not y then t.a,t.b=t.b,t.a; yeni='kopya' end
      elseif op=='cikar' then
        if x and y then yeni=x-y elseif y==0 then yeni='kopya' elseif t.a==t.b then yeni=0 end
      elseif op=='carp' then
        if x and y then yeni=x*y
        elseif y==1 then yeni='kopya'
        elseif y==0 then yeni=0
        elseif x==1 then t.a=t.b; yeni='kopya'
        elseif x==0 then yeni=0 end
      elseif op=='ve' then
        if x and y then yeni=x&y elseif y==0 then yeni=0 elseif y==-1 or t.a==t.b then yeni='kopya'
        elseif y and y>0 then
          local bs=Y.bit_siniri(f,t.a,0)
          if bs==0 then yeni=0
          elseif bs and bs<=63 then
            local mask=(bs==63) and math.maxinteger or ((1<<bs)-1)
            if (y&mask)==mask then yeni='kopya' end
          end
        end
      elseif op=='veya' then
        if x and y then yeni=x|y elseif y==0 or t.a==t.b then yeni='kopya' elseif y==-1 then yeni=-1 end
      elseif op=='xor' then
        if x and y then yeni=x~y elseif y==0 then yeni='kopya' elseif t.a==t.b then yeni=0 end
      elseif op=='sola' then
        if x and y then yeni=x<<(y&63) elseif y==0 then yeni='kopya' end
      elseif op=='saga' then

        if x and y then
          local n=y&63
          if t.isaretsiz then yeni=x>>n
          elseif x<0 then yeni=~((~x)>>n)
          else yeni=x>>n end
        elseif y==0 then yeni='kopya' end
      elseif op=='tersle' then if x then yeni=-x end
      elseif op=='bitnot' then if x then yeni=~x end
      elseif op=='genislet' then
        if x then
          local m=(1<<t.bit)-1
          local v=x&m
          if t.isaretli and v>=(1<<(t.bit-1)) then v=v-(1<<t.bit) end
          yeni=v
        end
      elseif op=='kiyas' then
        if x and y then
          local r
          if t.isaretsiz then
            r=({['==']=x==y,['!=']=x~=y,['<']=math.ult(x,y),['<=']=x==y or math.ult(x,y),
                ['>']=math.ult(y,x),['>=']=x==y or math.ult(y,x)})[t.iliski]
          else
            r=({['==']=x==y,['!=']=x~=y,['<']=x<y,['<=']=x<=y,
                ['>']=x>y,['>=']=x>=y})[t.iliski]
          end
          yeni=r and 1 or 0
        elseif t.a==t.b then
          yeni=(t.iliski=='==' or t.iliski=='<=' or t.iliski=='>=') and 1 or 0
        end
      elseif op=='sec' then
        local c=t.a and sb(t.a)
        if c then t.a=(c~=0) and t.b or t.c; yeni='kopya'
        elseif t.b==t.c then t.a=t.b; yeni='kopya' end
      end

      if yeni==nil and op=='kiyas' and t.iliski=='!=' and y==0 and not x
         and Y.mantiksal_mi(f,t.a,0) then yeni='kopya' end

      if yeni==nil and (op=='topla' or op=='cikar') and t.a and y and not x then
        local ic=f.d[t.a]
        local yc=ic and ic~=t and ic.a~=id and (ic.op=='topla' or ic.op=='cikar') and ic.b and sb(ic.b)
        if yc and not sb(ic.a) then
          local d1=(ic.op=='topla') and yc or -yc
          local d2=(op=='topla') and y or -y
          local top=d1+d2
          if top==0 then t.a=ic.a; yeni='kopya'
          else t.op='topla'; t.a=ic.a; t.b=Y.sabit(f,top); degisti=true end
        end
      elseif yeni==nil and (op=='ve' or op=='veya' or op=='xor') and t.a and y and not x then
        local ic=f.d[t.a]
        local yc=ic and ic~=t and ic.a~=id and ic.op==op and ic.b and sb(ic.b)
        if yc and not sb(ic.a) and ((f.u and f.u[t.a]==1) or (op=='ve' and (yc&y)==y)) then
          local m=(op=='ve') and (yc&y) or (op=='veya') and (yc|y) or (yc~y)
          t.a=ic.a; t.b=Y.sabit(f,m); degisti=true
        end
      elseif yeni==nil and op=='saga' and t.isaretsiz and t.a and y and y>0 and y<64 and not x then
        local ic=f.d[t.a]
        if ic and ic~=t and ic.a~=id and ic.op=='saga' and ic.isaretsiz and ic.b and sb(ic.b) then
          local a=sb(ic.b)&63
          if a+y<64 then t.a=ic.a; t.b=Y.sabit(f,a+y); degisti=true else yeni=0 end
        elseif ic and ic~=t and ic.a~=id and ic.op=='ve' and ic.b and sb(ic.b) and f.u and f.u[t.a]==1 then
          local s2=f.d[ic.a]
          local a=s2 and s2~=t and s2.a~=id and s2.op=='saga' and s2.isaretsiz and s2.b and sb(s2.b)
          if a then
            a=a&63
            local m=sb(ic.b)>>y
            if a+y>=64 or m==0 then yeni=0
            else

              local sb_sh=Y.sabit(f,a+y)
              local sb_m=Y.sabit(f,m)
              f.n=f.n+1
              local ysh_id=f.n
              local ysh={op='saga',a=s2.a,b=sb_sh,isaretsiz=true,id=ysh_id,blok=b,tur='i'}
              f.d[ysh_id]=ysh
              for j,z in ipairs(b.k) do if z==id then table.insert(b.k,j,ysh_id); break end end
              t.op='ve'; t.a=ysh_id; t.b=sb_m; t.isaretsiz=nil; degisti=true
            end
          end
        end
      end

      if yeni==nil and (op=='sola' or op=='carp') and t.a and t.b and y then
        local ic=f.d[t.a]
        local yc=ic.b and sb(ic.b)
        if yc and (ic.op=='sola' or ic.op=='carp') and f.u and f.u[t.a]==1 then
          local c1=(ic.op=='sola') and (1<<(yc&63)) or yc
          local c2=(op=='sola') and (1<<(y&63)) or y
          local carpim=c1*c2
          if c1~=0 and carpim//c1==c2 then
            t.op='carp'; t.a=ic.a; t.b=Y.sabit(f,carpim); degisti=true
          end
        end
      end
      if yeni=='kopya' then
        t.op='kopya'; degisti=true
      elseif yeni~=nil and math.type(yeni)=='integer' then
        t.op='kopya'; t.a=Y.sabit(f,yeni); t.b=nil; t.c=nil; degisti=true
      end
    end
  end
  return degisti
end

function Y.gvn(f)
  local tablo={}
  local degisti=false
  local sira={}
  local function gez(b)
    local yerel={}
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if Y.saf[t.op] and t.op~='sabit' and t.op~='phi' then
        local a=imza(t,f)
        local onceki=tablo[a]
        if onceki and f.d[onceki].op~='kopya' and Y.deger_baskin(f,onceki,id) then
          t.op='kopya'; t.a=onceki; t.b=nil; t.c=nil; degisti=true
        else
          tablo[a]=id; yerel[#yerel+1]=a
        end
      end
    end
    for _,c in ipairs(f.dom_cocuk[b.no]) do gez(c) end
    for _,a in ipairs(yerel) do tablo[a]=nil end
  end
  gez(f.duz[1])
  return degisti
end

Y.adres_cok_kullanim=os.getenv('YB_ADRES_COK')~='0'
Y.adres_ham_indeks=os.getenv('YB_HAM_INDEKS')=='1'
Y.adres_yeniden=os.getenv('YB_ADRES_YENIDEN')~='0'
Y.adres_ofset_ayir=os.getenv('YB_OFSET_AYIR')~='0'
YB_AYIR_MAX=tonumber(os.getenv('YB_AYIR_MAX') or ''); YB_AYIR_SAY=0; YB_AYIR_IZ=os.getenv('YB_AYIR_IZ')
function Y.adres_katla(f,H)
  local u=Y.kullanim(f)
  local x64=H and H.x64
  local function sb(id) local t=f.d[id]; if t and t.op=='sabit' then return t.s end end
  local function ofset_ok(v) return not x64 or (v>=-2000000000 and v<=2000000000) end
  for _,b in ipairs(f.bloklar) do
    local kopya={}; for x,y in ipairs(b.k) do kopya[x]=y end
    for _,id in ipairs(kopya) do
      local t=f.d[id]
      if t.op=='ongetir' and t.a then
        local taban=t.a
        local ofset=t.ofset or 0
        local indeks,olcek=t.c,t.olcek or 1
        local devam,tur=true,0
        while devam and tur<6 do
          devam=false; tur=tur+1
          local tt=f.d[taban]
          if tt.op~='topla' then break end
          local sa,sb2=sb(tt.a),sb(tt.b)
          local c,nxt
          if sb2 then c,nxt=sb2,tt.a elseif sa then c,nxt=sa,tt.b end
          if c then
            local no=ofset+c
            if x64 and no>=-2000000000 and no<=2000000000 then ofset=no; taban=nxt; devam=true
            elseif not x64 and no>=0 and no%8==0 and no//8<4096 then ofset=no; taban=nxt; devam=true
            else break end
          elseif x64 and not indeks and (u[taban]==1 or Y.adres_cok_kullanim) then
            local ta,tb=f.d[tt.a],f.d[tt.b]
            local function olcek_al(n)
              local k=n.b and sb(n.b)
              if n.op=='carp' and (k==2 or k==4 or k==8) then return n.a,k end
              if n.op=='sola' and k and k>=1 and k<=3 then return n.a,1<<k end
            end
            local ia,oa=olcek_al(ta); local ib,ob=olcek_al(tb)
            if ib and (u[tt.b]==1 or Y.adres_cok_kullanim) then indeks,olcek,taban,devam=ib,ob,tt.a,true
            elseif ia and (u[tt.a]==1 or Y.adres_cok_kullanim) then indeks,olcek,taban,devam=ia,oa,tt.b,true
            elseif u[taban]==1 then
              if tb.op=='topla' and ta.op~='topla' then indeks,olcek,taban,devam=tt.a,1,tt.b,true
              else indeks,olcek,taban,devam=tt.b,1,tt.a,true end
            end
          else break end
        end
        t.a=taban; t.ofset=ofset; t.c=indeks; t.olcek=olcek
      elseif t.op=='yukle' or t.op=='sakla' then
        local taban=t.a
        local ofset,indeks,olcek=0,nil,1
        local genislik=t.bit//8

        local devam=true
        local tur=0
        while devam and tur<8 do
          devam=false; tur=tur+1
          local tt=f.d[taban]

          local sabitli=tt.op=='topla' and (sb(tt.a) or sb(tt.b))
          local cok=Y.adres_cok_kullanim

          if Y.adres_yeniden and tt.op=='topla' and not sabitli and not indeks then
            local ic_id,dis_id
            local ta,tb=f.d[tt.a],f.d[tt.b]
            if tb.op=='topla' and (sb(tb.b) or sb(tb.a)) then ic_id,dis_id=tt.b,tt.a
            elseif ta.op=='topla' and (sb(ta.b) or sb(ta.a)) then ic_id,dis_id=tt.a,tt.b end
            if ic_id then
              local ic=f.d[ic_id]
              local c,x=sb(ic.b),ic.a
              if not c then c,x=sb(ic.a),ic.b end
              if c and x and f.d[x].op~='sabit' and ofset_ok(ofset+c) then
                f.n=f.n+1
                local yeni={op='topla',a=dis_id,b=x,id=f.n,blok=b,tur='i'}
                f.d[f.n]=yeni
                for j,y in ipairs(b.k) do if y==id then table.insert(b.k,j,f.n); break end end
                u[f.n]=1; u[x]=(u[x] or 0)+1
                ofset=ofset+c; taban=f.n; devam=true; goto sonraki_tur
              end
            end
          end
          if tt.op=='topla' and (u[taban]==1 or sabitli or (cok and not indeks)) then
            local sa,sb2=sb(tt.a),sb(tt.b)
            if sb2 and ofset_ok(ofset+sb2) then ofset=ofset+sb2; taban=tt.a; devam=true
            elseif sa and ofset_ok(ofset+sa) then ofset=ofset+sa; taban=tt.b; devam=true
            elseif not indeks and (u[taban]==1 or cok) then

              local ta,tb=f.d[tt.a],f.d[tt.b]
              local function olcek_al(n)
                local k=n.b and sb(n.b)
                if not k then return nil end
                if x64 then
                  if n.op=='carp' and (k==2 or k==4 or k==8) then return n.a,k end
                  if n.op=='sola' and k>=1 and k<=3 then return n.a,1<<k end
                elseif genislik>1 then
                  if n.op=='carp' and k==genislik then return n.a,genislik end
                  if n.op=='sola' and k>=1 and k<=3 and (1<<k)==genislik then return n.a,genislik end
                end
              end
              local ib,ob=olcek_al(tb); local ia,oa=olcek_al(ta)
              if ib and (u[tt.b]==1 or cok) then
                indeks=ib; olcek=ob; taban=tt.a; devam=true
              elseif ia and (u[tt.a]==1 or cok) then
                indeks=ia; olcek=oa; taban=tt.b; devam=true
              elseif genislik==1 or Y.adres_ham_indeks then

                indeks=tt.b; olcek=1; taban=tt.a; devam=true
              end
            end
          end
          ::sonraki_tur::
        end
        local ayir_ok=Y.adres_ofset_ayir and not (x64 and ofset>=-2000000000 and ofset<=2000000000)
        if indeks and ofset~=0 and ayir_ok and (not YB_AYIR_MAX or YB_AYIR_SAY<YB_AYIR_MAX) then
          YB_AYIR_SAY=(YB_AYIR_SAY or 0)+1; if YB_AYIR_IZ and YB_AYIR_SAY==YB_AYIR_MAX then io.stderr:write('AYIR '..f.ad..'\n') end

          local sid=Y.sabit(f,ofset)
          f.n=f.n+1
          local yeni={op='topla',a=taban,b=sid,id=f.n,blok=b,tur='i',licm_zorla=Y.licm_ofset}
          f.d[f.n]=yeni
          for j,x in ipairs(b.k) do if x==id then table.insert(b.k,j,f.n); break end end
          u[f.n]=1; taban=f.n; ofset=0
        end
        t.a=taban; t.ofset=ofset; t.c=indeks; t.olcek=olcek
      end
    end
  end
end

function Y.genislet_ele(f)
  local degisti=false
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op=='sakla' and t.b then

        local v=f.d[t.b]
        if v and v.op=='genislet' and v.bit>=t.bit then t.b=v.a; degisti=true end
      end
      if t.op=='genislet' then
        local a=f.d[t.a]
        if a.op=='ve' and t.bit<64 and a.b and f.d[a.b] and f.d[a.b].op=='sabit' then
          local maske=(1<<t.bit)-1
          if (f.d[a.b].s&maske)==maske then t.a=a.a; a=f.d[t.a]; degisti=true end
        end
        if a.op=='genislet' and a.bit==t.bit and a.isaretli==t.isaretli then
          t.op='kopya'; degisti=true
        elseif a.op=='yukle' and a.bit==t.bit and (a.isaretli==t.isaretli) then
          t.op='kopya'; degisti=true
        elseif a.op=='yukle' and a.bit<t.bit and not a.isaretli then
          t.op='kopya'; degisti=true
        elseif t.bit==64 then
          t.op='kopya'; degisti=true
        elseif a.op=='sabit' then
          local m=(1<<t.bit)-1; local v=a.s&m
          if t.isaretli and v>=(1<<(t.bit-1)) then v=v-(1<<t.bit) end
          if v==a.s then t.op='kopya'; degisti=true end
        else
          local bs=Y.bit_siniri(f,t.a,0)
          if bs and ((not t.isaretli and bs<=t.bit) or (t.isaretli and bs<t.bit)) then
            t.op='kopya'; degisti=true
          end
        end
      end
    end
  end
  return degisti
end

local function usuz_kucuk(a,b) return (a~math.mininteger)<(b~math.mininteger) end
local function usuz_bol(a,b)
  if b<0 then return usuz_kucuk(a,b) and 0 or 1,usuz_kucuk(a,b) and a or a-b end
  if a>=0 then return a//b,a%b end
  local q=((a>>1)//b)<<1
  local r=a-q*b
  if not usuz_kucuk(r,b) then q=q+1; r=r-b end
  return q,r
end

function Y.sihir_isaretli(d)
  local iki63=math.mininteger
  local ad=d<0 and -d or d
  local t=iki63+((d>>63)&1)
  local _,m=usuz_bol(t,ad)
  local anc=t-1-m
  local p=63
  local q1,r1=usuz_bol(iki63,anc)
  local q2,r2=usuz_bol(iki63,ad)
  local delta
  repeat
    p=p+1
    q1=q1*2; r1=r1*2
    if not usuz_kucuk(r1,anc) then q1=q1+1; r1=r1-anc end
    q2=q2*2; r2=r2*2
    if not usuz_kucuk(r2,ad) then q2=q2+1; r2=r2-ad end
    delta=ad-r2
  until not (usuz_kucuk(q1,delta) or (q1==delta and r1==0))
  local M=q2+1
  if d<0 then M=-M end
  return M,p-64
end

function Y.sihir_isaretsiz(d)
  local iki63=math.mininteger
  local hepsi=-1
  local _,m=usuz_bol(hepsi-d+1-1,d)

  local _,m2=usuz_bol(hepsi-d,d)
  local nc=hepsi-m2-d+d
  nc=hepsi-((function() local _,r=usuz_bol(hepsi-d,d); return r end)())
  local p=63
  local ekle=false
  local q1,r1=usuz_bol(iki63,nc)
  local q2,r2=usuz_bol(iki63-1,d)
  local delta
  repeat
    p=p+1
    if not usuz_kucuk(r1,nc-r1) then q1=q1*2+1; r1=r1*2-nc
    else q1=q1*2; r1=r1*2 end
    if not usuz_kucuk(r2+1,d-r2) then
      if not usuz_kucuk(q2,iki63-1) then ekle=true end
      q2=q2*2+1; r2=r2*2+1-d
    else
      if not usuz_kucuk(q2,iki63) then ekle=true end
      q2=q2*2; r2=r2*2+1
    end
    delta=d-1-r2
  until not (p<128 and (usuz_kucuk(q1,delta) or (q1==delta and r1==0)))
  return q2+1,p-64,ekle
end

function Y.bit_siniri(f,id,derin,ziyaret,butce)
  local t=f.d[id]
  if not t or derin>10 then return nil end
  ziyaret=ziyaret or {}
  if ziyaret[id] then return nil end
  butce=butce or {n=0}
  butce.n=butce.n+1
  if butce.n>64 then return nil end
  local function bs(x) return Y.bit_siniri(f,x,derin+1,ziyaret,butce) end
  local function sabit(x) local c=x and f.d[x]; if c and c.op=='sabit' then return c.s end end
  local function bit_sayisi(v)
    if v<0 then return nil end
    local n=0; while v>0 do n=n+1; v=v>>1 end; return n
  end
  local op=t.op
  if op=='sabit' then
    return bit_sayisi(t.s)
  elseif op=='yukle' then
    if t.bit<64 and not t.isaretli then return t.bit end
  elseif op=='kiyas' or op=='fkiyas' then return 1
  elseif op=='ilk_bit' or op=='son_bit' or op=='bit_say' then return 7
  elseif op=='kopya' then return bs(t.a)
  elseif op=='phi' and derin<=4 and t.girdi and #t.girdi>0 and #t.girdi<=6 then
    ziyaret[id]=true
    local en,iv_var,ok=0,false,true
    for _,g in ipairs(t.girdi) do
      local on,val=g[1],g[2]
      if val~=id then
        local vt=val and f.d[val]
        local adim
        if vt and vt.op=='topla' then
          if vt.a==id then adim=sabit(vt.b) elseif vt.b==id then adim=sabit(vt.a) end
        end
        if adim and adim>0 and adim<(1<<60) then
          iv_var=true
          local function kiyas_ust(blok,hedef_b,deg)
            local ps=blok and blok.son and f.d[blok.son]
            local k=ps and ps.op=='kosul' and f.d[ps.a]
            if not (k and k.op=='kiyas' and ps.dogru~=ps.yanlis) then return nil end
            local il,c=k.iliski,nil
            if k.a==deg then c=sabit(k.b)
            elseif k.b==deg then
              c=sabit(k.a)
              il=({['<']='>',['<=']='>=',['>']='<',['>=']='<=',['==']='==',['!=']='!='})[il]
            end
            if not c then return nil end
            if ps.dogru==hedef_b then
              if il=='<' then return c-1 elseif il=='<=' or il=='==' then return c end
            elseif ps.yanlis==hedef_b then
              if il=='>=' then return c-1 elseif il=='>' then return c end
            end
          end

          local ust=kiyas_ust(on,t.blok,val)

          if not ust and f.idom and t.blok and t.blok.son then
            local hs=f.d[t.blok.son]
            if hs and hs.op=='kosul' and hs.dogru~=hs.yanlis then
              for _,G in ipairs({hs.dogru,hs.yanlis}) do
                if Y.baskin_mi(f,G,on) then
                  local u0=kiyas_ust(t.blok,G,id)
                  if u0 and u0>=0 and u0<(1<<60) then ust=u0+adim; break end
                end
              end
            end
          end
          if ust and ust>=0 and ust<(1<<60) then
            local b=bit_sayisi(ust)
            if b>en then en=b end
          else ok=false; break end
        else
          local b=bs(val)
          if not b then ok=false; break end
          if b>en then en=b end
        end
      end
    end
    ziyaret[id]=nil
    if ok and (not iv_var or en<=60) then return en end
  elseif op=='ve' then
    local x,y=bs(t.a),bs(t.b)
    if x and y then return math.min(x,y) end
    return x or y
  elseif op=='veya' or op=='xor' then
    local x,y=bs(t.a),bs(t.b)
    if x and y then return math.max(x,y) end
  elseif op=='saga' then
    local c=sabit(t.b)
    if c and c>0 and c<64 then
      local x=bs(t.a)
      if x then return math.max(0,x-c) end
      if t.isaretsiz then return 64-c end
    end
  elseif op=='sola' then
    local c=sabit(t.b); local x=bs(t.a)
    if c and c>=0 and x and x+c<=62 then return x+c end
  elseif op=='topla' then
    local x,y=bs(t.a),bs(t.b)
    if x and y and math.max(x,y)+1<=62 then return math.max(x,y)+1 end
  elseif op=='carp' then
    local x,y=bs(t.a),bs(t.b)
    if x and y and x+y<=62 then return x+y end
  elseif op=='sec' then
    local x,y=bs(t.b),bs(t.c)
    if x and y then return math.max(x,y) end
  elseif op=='genislet' then
    local x=bs(t.a)
    if x and x<t.bit then return x end
    if not t.isaretli then return x and math.min(x,t.bit) or t.bit end
  end
  return nil
end

function Y.bolme_indir(f)
  local degisti=false
  for _,b in ipairs(f.bloklar) do
    local anlik={}
    for i,id in ipairs(b.k) do anlik[i]=id end
    for _,id in ipairs(anlik) do
      local t=f.d[id]
      if (t.op=='bol' or t.op=='kalan') and t.b then
        local bt=f.d[t.b]
        if bt.op=='sabit' and bt.s~=0 then
          local d=bt.s
          local kalan=(t.op=='kalan')
          local x=t.a
          local yeni={}
          local function ekle(o)
            local nid=Y.ek(f,nil,o)
            f.d[nid].blok=b
            yeni[#yeni+1]=nid
            return nid
          end
          local q
          local us=nil
          if d>0 and (d&(d-1))==0 then us=0; while (1<<us)~=d do us=us+1 end end

          local isaretsiz=t.isaretsiz or (d>0 and Y.bit_siniri(f,x,0)~=nil and Y.bit_siniri(f,x,0)<=63)
          if isaretsiz and us and kalan and us>0 then
            q=ekle({op='ve',a=x,b=Y.sabit(f,d-1)}); kalan=false
          elseif d==1 then q=x
          elseif not t.isaretsiz and d==-1 then
            q=ekle({op='tersle',a=x})
          elseif isaretsiz and us then
            q=(us==0) and x or ekle({op='saga',a=x,b=Y.sabit(f,us),isaretsiz=true})
          elseif not t.isaretsiz and us then
            if us==0 then q=x
            elseif us==1 then
              local m=ekle({op='saga',a=x,b=Y.sabit(f,63),isaretsiz=true})
              local a2=ekle({op='topla',a=x,b=m})
              q=ekle({op='saga',a=a2,b=Y.sabit(f,1),isaretsiz=false})
            else
              local s=ekle({op='saga',a=x,b=Y.sabit(f,63),isaretsiz=false})
              local m=ekle({op='saga',a=s,b=Y.sabit(f,64-us),isaretsiz=true})
              local a2=ekle({op='topla',a=x,b=m})
              q=ekle({op='saga',a=a2,b=Y.sabit(f,us),isaretsiz=false})
            end
          elseif isaretsiz then
            local M,sh,ekle_bayrak=Y.sihir_isaretsiz(d)
            local h=ekle({op='carp_yuksek',a=x,b=Y.sabit(f,M)})
            if ekle_bayrak then
              local c=ekle({op='cikar',a=x,b=h})
              local c1=ekle({op='saga',a=c,b=Y.sabit(f,1),isaretsiz=true})
              local c2=ekle({op='topla',a=c1,b=h})
              q=ekle({op='saga',a=c2,b=Y.sabit(f,sh-1),isaretsiz=true})
            else
              q=(sh==0) and h or ekle({op='saga',a=h,b=Y.sabit(f,sh),isaretsiz=true})
            end
          else
            local M,sh=Y.sihir_isaretli(d)
            local h=ekle({op='carp_yuksek_s',a=x,b=Y.sabit(f,M)})
            if d>0 and M<0 then h=ekle({op='topla',a=h,b=x})
            elseif d<0 and M>0 then h=ekle({op='cikar',a=h,b=x}) end
            if sh>0 then h=ekle({op='saga',a=h,b=Y.sabit(f,sh),isaretsiz=false}) end
            local u=ekle({op='saga',a=h,b=Y.sabit(f,63),isaretsiz=true})
            q=ekle({op='topla',a=h,b=u})
          end
          if kalan then
            local mm=ekle({op='carp',a=q,b=Y.sabit(f,d)})
            q=ekle({op='cikar',a=x,b=mm})
          end
          t.op='kopya'; t.a=q; t.b=nil; t.c=nil

          local konum
          for i,q2 in ipairs(b.k) do if q2==id then konum=i end end
          for i=#yeni,1,-1 do table.insert(b.k,konum,yeni[i]) end
          degisti=true
        end
      end
    end
  end
  return degisti
end

function Y.maliyet(f)
  local n=0
  local function sb(id) local t=f.d[id]; return t and t.op=='sabit' end
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      local ucuz=false
      if Y.maliyet_ince then

        local o=t.op
        if o=='genislet' or o=='genel_adres' or o=='yuva_adres' then ucuz=true
        elseif (o=='topla' or o=='carp' or o=='sola') and (sb(t.a) or sb(t.b)) then ucuz=true end
      end
      if t.op~='sabit' and t.op~='phi' and t.op~='kopya' and not ucuz then n=n+1 end
      if t.op=='cagri' or t.op=='ic' then n=n+6 end
    end
  end
  return n,#f.bloklar
end
Y.maliyet_ince=os.getenv('YB_MALIYET_INCE')=='1'

local function kopyala(hedef,kaynak,arg)
  local dh,bh={},{}
  for _,b in ipairs(kaynak.bloklar) do
    local n=Y.blok(hedef)
    n.muhurlu=true
    bh[b]=n
  end
  local function d(id)
    if id==nil then return nil end
    return dh[id] or id
  end

  for _,b in ipairs(kaynak.bloklar) do
    local n=bh[b]
    for _,id in ipairs(b.k) do
      local t=kaynak.d[id]
      if t.op=='sabit' then
        dh[id]=Y.sabit(hedef,t.s)
      else
        local y={}
        for k,v in pairs(t) do y[k]=v end
        y.id=nil; y.blok=n; y.konum=nil
        hedef.n=hedef.n+1
        y.id=hedef.n; hedef.d[hedef.n]=y
        dh[id]=hedef.n
        n.k[#n.k+1]=hedef.n
      end
    end
  end

  for _,b in ipairs(kaynak.bloklar) do
    local n=bh[b]
    for _,id in ipairs(n.k) do
      local y=hedef.d[id]
      y.a=d(y.a); y.b=d(y.b); y.c=d(y.c)
      if y.args then
        local a2={}
        for i,x in ipairs(y.args) do a2[i]=d(x) end
        y.args=a2
      end
      if y.dolayli then y.dolayli=d(y.dolayli) end
      if y.bolge then
        local k=dh[y.bolge.kok]
        y.bolge=k and {kok=k,ofs=y.bolge.ofs,boy=y.bolge.boy} or nil
      end
      if y.girdi then
        local g2={}
        for i,g in ipairs(y.girdi) do g2[i]={bh[g[1]],d(g[2])} end
        y.girdi=g2
      end
      if y.hedef then y.hedef=bh[y.hedef] end
      if y.dogru then y.dogru=bh[y.dogru]; y.yanlis=bh[y.yanlis] end
      if y.ofset and (y.op=='yuva_adres') then y.ofset=y.ofset+hedef.yuva_kaydirma end
    end
  end

  for _,b in ipairs(kaynak.bloklar) do
    local n=bh[b]
    n.oncul={}; n.ardil={}
  end
  for _,b in ipairs(kaynak.bloklar) do
    local n=bh[b]
    local t=hedef.d[n.k[#n.k]]
    if t then
      if t.op=='dal' then Y.bagla(n,t.hedef)
      elseif t.op=='kosul' then Y.bagla(n,t.dogru); Y.bagla(n,t.yanlis) end
    end
    n.bitti=true; n.son=n.k[#n.k]
  end

  for _,b in ipairs(kaynak.bloklar) do
    for _,id in ipairs(bh[b].k) do
      local y=hedef.d[id]
      if y.op=='param' then y.op='kopya'; y.a=arg[y.sira] or Y.sabit(hedef,0) end
    end
  end
  return bh[kaynak.bloklar[1]],bh
end

Y.inline_dongu_siniri=tonumber(os.getenv('YB_INLINE_DONGU') or '80')
Y.inline_yaprak_siniri=tonumber(os.getenv('YB_INLINE_YAPRAK') or '0')
Y.inline_sicak_siniri=tonumber(os.getenv('YB_INLINE_SICAK') or '120')
function Y.inline(f,ir_tablo,siniri)
  local degisti=false
  local blok_listesi={}
  for _,b in ipairs(f.bloklar) do blok_listesi[#blok_listesi+1]=b end
  for _,b in ipairs(blok_listesi) do
    local i=1
    while i<=#b.k do
      local id=b.k[i]
      local t=f.d[id]
      local dongude=f.blok_derinlik and (f.blok_derinlik[b] or 0)>0
      if t.op=='cagri' and t.ad and ir_tablo[t.ad] and ir_tablo[t.ad]~=f
         and (ir_tablo[t.ad].inline_uygun or ir_tablo[t.ad].inline_sicak
              or ir_tablo[t.ad].inline_az or ir_tablo[t.ad].inline_yaprak or (dongude and ir_tablo[t.ad].inline_dongu)) then
        local c=ir_tablo[t.ad]

        local sonra=Y.blok(f); sonra.muhurlu=true
        if f.blok_derinlik then f.blok_derinlik[sonra]=f.blok_derinlik[b] end
        for j=i+1,#b.k do sonra.k[#sonra.k+1]=b.k[j]; f.d[b.k[j]].blok=sonra end
        for j=#b.k,i,-1 do b.k[j]=nil end
        sonra.ardil=b.ardil; sonra.bitti=b.bitti; sonra.son=b.son
        for _,x in ipairs(sonra.ardil) do
          for k,y in ipairs(x.oncul) do if y==b then x.oncul[k]=sonra end end
          for _,pid in ipairs(x.k) do
            local pt=f.d[pid]
            if pt.op~='phi' then break end
            for _,g in ipairs(pt.girdi) do if g[1]==b then g[1]=sonra end end
          end
        end
        b.ardil={}; b.bitti=false; b.son=nil
        f.yuva_kaydirma=f.yuva
        f.yuva=f.yuva+c.yuva
        local giris,bh=kopyala(f,c,t.args)
        Y.ek(f,b,{op='dal',hedef=giris}); b.bitti=true; b.son=b.k[#b.k]
        Y.bagla(b,giris)

        local donusler={}
        for _,eski in ipairs(c.bloklar) do
          local n=bh[eski]
          local son=f.d[n.son]
          if son and son.op=='don' then
            donusler[#donusler+1]={n,son.a}
            son.op='dal'; son.hedef=sonra; son.a=nil
            n.ardil={}
            Y.bagla(n,sonra)
          end
        end

        local sonuc
        if #donusler==1 then sonuc=donusler[1][2]
        else
          local phi=Y.ek_bas(f,sonra,{op='phi',girdi={}})
          for _,r in ipairs(donusler) do
            f.d[phi].girdi[#f.d[phi].girdi+1]={r[1],r[2]}
          end
          sonuc=phi
        end

        t.op='kopya'; t.a=sonuc; t.args=nil; t.ad=nil
        degisti=true
        b=sonra; i=1
      else
        i=i+1
      end
    end
  end
  return degisti
end

function Y.yeniden_dagit(f)
  local u=Y.kullanim(f)
  local degisti=false
  local function sb(id) local t=f.d[id]; if t and t.op=='sabit' then return t.s end end
  for _,b in ipairs(f.bloklar) do
    local anlik={}
    for i,id in ipairs(b.k) do anlik[i]=id end
    for _,id in ipairs(anlik) do
      local t=f.d[id]
      if t.op=='carp' and t.b and sb(t.b) then
        local w=sb(t.b)
        local ic=f.d[t.a]
        if ic.op=='topla' and u[t.a]==1 and ic.b and sb(ic.b) then
          local c=sb(ic.b)
          if math.abs(c)<0x4000000 and math.abs(w)<0x4000000 then
            local yeni=Y.ek(f,nil,{op='carp',a=ic.a,b=t.b})
            f.d[yeni].blok=b
            t.op='topla'; t.a=yeni; t.b=Y.sabit(f,c*w)
            local konum
            for i,q in ipairs(b.k) do if q==id then konum=i end end
            table.insert(b.k,konum,yeni)
            degisti=true
          end
        end
      end
    end
  end
  return degisti
end

function Y.dongular(f)
  local geri={}
  for _,b in ipairs(f.duz) do
    for _,s in ipairs(b.ardil) do
      if Y.baskin_mi(f,s,b) then geri[#geri+1]={b,s} end
    end
  end
  local dongular={}
  for _,e in ipairs(geri) do
    local kuyruk,bas=e[1],e[2]
    local govde={[bas]=true}
    local yigin={kuyruk}
    if kuyruk~=bas then govde[kuyruk]=true end
    while #yigin>0 do
      local x=table.remove(yigin)
      for _,o in ipairs(x.oncul) do
        if not govde[o] then govde[o]=true; yigin[#yigin+1]=o end
      end
    end
    local var=false
    for _,d in ipairs(dongular) do if d.bas==bas then
      for k in pairs(govde) do d.govde[k]=true end; var=true
    end end
    if not var then dongular[#dongular+1]={bas=bas,govde=govde} end
  end

  for _,d in ipairs(dongular) do
    local sira={}
    for b in pairs(d.govde) do sira[#sira+1]=b end
    table.sort(sira,function(x,y) return x.sira<y.sira end)
    d.sira=sira
  end

  table.sort(dongular,function(a,b)
    if #a.sira~=#b.sira then return #a.sira<#b.sira end
    return a.bas.sira<b.bas.sira
  end)
  return dongular
end

function Y.on_blok(f,d)
  local bas=d.bas
  local disardan={}
  for _,o in ipairs(bas.oncul) do
    if not d.govde[o] then disardan[#disardan+1]=o end
  end
  if #disardan==1 then
    local o=disardan[1]
    if #o.ardil==1 then return o end
  end
  return nil
end

Y.licm_ucuz_sinir=tonumber(os.getenv('YB_LICM_UCUZ') or '12')
Y.licm_ucuz={topla=1,cikar=1,ve=1,veya=1,xor=1,sola=1,saga=1,genislet=1,yuva_adres=1,tersle=1,bitnot=1}
function Y.licm(f)
  local degisti=false
  Y.kok_analiz(f)
  local dongular=Y.dongular(f)
  for _,d in ipairs(dongular) do
    local on=Y.on_blok(f,d)

    local yuk_ok=true
    local saklar={}
    local cagri_var,bellek_bozan=false,false
    for _,b in ipairs(d.sira) do
      for _,id in ipairs(b.k) do
        local o=f.d[id].op
        if o=='sakla' then yuk_ok=false; saklar[#saklar+1]=f.d[id]
        elseif o=='cagri' or o=='ic' then yuk_ok=false; cagri_var=true
        elseif o=='atomik' or o=='bkopya' or o=='bsifir' then yuk_ok=false; bellek_bozan=true end
      end
    end

    local function yuk_tasinir(t,b)
      local k=Y.erisim_koku(f,t)
      if k and k.readonly and (b==d.bas or not t.c) then return true end
      if yuk_ok then return true end
      if bellek_bozan or b~=d.bas then return false end
      if cagri_var then
        if not (k and k.tur=='yuva' and not (f.kacan_yuva and f.kacan_yuva[k.ofset])) then return false end
      end
      for _,st in ipairs(saklar) do if not Y.ayrik(f,t,st) then return false end end
      return true
    end

    local boy=0
    for _,b in ipairs(d.sira) do boy=boy+#b.k end
    local ucuz_yok=boy>Y.licm_ucuz_sinir
    if on then
      local tanim_ici={}
      for _,b in ipairs(d.sira) do
        for _,id in ipairs(b.k) do tanim_ici[id]=true end
      end
      local ilerleme=true
      while ilerleme do
        ilerleme=false
        for _,b in ipairs(d.sira) do
          local i=1
          while i<=#b.k do
            local id=b.k[i]
            local t=f.d[id]
            local tasinabilir=(Y.saf[t.op] or (t.op=='yukle' and yuk_tasinir(t,b)))
                              and t.op~='phi' and t.op~='param'
                              and not (ucuz_yok and (Y.licm_ucuz[t.op] or (cagri_var and t.op=='genel_adres')) and not t.licm_zorla)
            if tasinabilir then
              local function disarida(x) return x==nil or not tanim_ici[x] end
              if disarida(t.a) and disarida(t.b) and disarida(t.c) then
                table.remove(b.k,i)
                table.insert(on.k,#on.k,id)
                t.blok=on; tanim_ici[id]=nil
                degisti=true; ilerleme=true
              else i=i+1 end
            else i=i+1 end
          end
        end
      end
    end
  end
  return degisti
end

local X={}
Y.X64=X

X.kosul={['==']=0x4,['!=']=0x5,['<']=0xc,['>=']=0xd,['>']=0xf,['<=']=0xe}
X.kosul_u={['==']=0x4,['!=']=0x5,['<']=0x2,['>=']=0x3,['>']=0x7,['<=']=0x6}
X.ters={[0x4]=0x5,[0x5]=0x4,[0x2]=0x3,[0x3]=0x2,[0x6]=0x7,[0x7]=0x6,
        [0xc]=0xd,[0xd]=0xc,[0xe]=0xf,[0xf]=0xe}

X.ikili={topla=0x01,cikar=0x29,ve=0x21,veya=0x09,xor=0x31}
X.ikili_imm={topla=0,veya=1,ve=4,cikar=5,xor=6}
X.kaydir_digit={sola=4,saga_u=5,saga_s=7}

function X.yeni(f,E,H)
  local M={f=f,E=E,H=H}
  local bytes,hex,u32=E.bytes,E.hex,E.u32
  local function b1(v) bytes(string.char(v&0xff)) end
  local function i32(v) bytes(string.pack('<i4',v)) end
  local kazi_kume={[H.kazi[1]]=true,[H.kazi[2]]=true,[H.kazi[3]]=true}
  M.kazi_ofset={}; M.kazi_konum=-1
  local function kazi_kontrol()
    if M.kazi_konum~=E.kod_boy() or Y.son_isaret_konum==E.kod_boy() then M.kazi_ofset={} end
  end
  local function kazi_boz(r) if r and kazi_kume[r] then M.kazi_ofset[r]=nil end end

  function M.rr(w,opcode,reg,rm)
    kazi_kontrol()
    local sadece_bayrak=(opcode==0x39 or opcode==0x3b or opcode==0x85 or opcode==0x0fa3
                         or ((opcode==0x83 or opcode==0x81) and reg==7)
                         or (opcode==0xf7 and reg==0))
    if not sadece_bayrak then
      if opcode==0x89 or opcode==0x01 or opcode==0x29 or opcode==0x21 or opcode==0x09 or opcode==0x31
         or opcode==0x83 or opcode==0x81 or opcode==0xc1 or opcode==0xd3 or opcode==0xf7 or opcode==0xd1
         or opcode==0x0fab or opcode==0x0fb3 or opcode==0x0fbb then
        kazi_boz(rm)
      else
        kazi_boz(reg); kazi_boz(rm)
      end
    end
    local rex=(w and 0x48 or 0x40)|(((reg>>3)&1)<<2)|((rm>>3)&1)
    if rex~=0x40 then b1(rex) end
    if opcode>0xff then b1(opcode>>8) end
    b1(opcode)
    b1(0xc0|((reg&7)<<3)|(rm&7))
    M.kazi_konum=E.kod_boy()
  end

  function M.mr(w,opcode,reg,taban,indeks,olcek,yer,zorla_rex,bias)
    kazi_kontrol()
    local yazmaz=(opcode==0x89 or opcode==0x88 or opcode==0xc7 or opcode==0xc6
                  or opcode==0x39 or opcode==0x3b or opcode==0x85 or opcode==0x83
                  or opcode==0x81 or opcode==0x80 or opcode==0xf7 or opcode==0x0f18)
    if not yazmaz then kazi_boz(reg) end
    local x=indeks or 0
    if taban=='rip' then

      local rex=(w and 0x48 or 0x40)|(((reg>>3)&1)<<2)
      if rex~=0x40 or zorla_rex then b1(rex) end
      if opcode>0xff then b1(opcode>>8) end
      b1(opcode)
      b1((0<<6)|((reg&7)<<3)|5)
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),yer.g,extra=yer.ofset,bias=bias}
      i32(0)
      M.kazi_konum=E.kod_boy()
      return
    end
    if taban==nil then

      local rex=(w and 0x48 or 0x40)|(((reg>>3)&1)<<2)|(((x>>3)&1)<<1)
      if rex~=0x40 or zorla_rex then b1(rex) end
      if opcode>0xff then b1(opcode>>8) end
      b1(opcode)
      b1((0<<6)|((reg&7)<<3)|4)
      local o=({[1]=0,[2]=1,[4]=2,[8]=3})[olcek or 1]
      b1((o<<6)|((x&7)<<3)|5)
      i32(yer or 0)
      M.kazi_konum=E.kod_boy()
      return
    end
    local rex=(w and 0x48 or 0x40)|(((reg>>3)&1)<<2)|(((x>>3)&1)<<1)|((taban>>3)&1)
    if rex~=0x40 or zorla_rex then b1(rex) end
    if opcode>0xff then b1(opcode>>8) end
    b1(opcode)
    local sib=indeks~=nil or (taban&7)==4
    local mod
    if yer==0 and (taban&7)~=5 then mod=0
    elseif yer>=-128 and yer<=127 then mod=1
    else mod=2 end
    if sib then
      b1((mod<<6)|((reg&7)<<3)|4)
      local o=({[1]=0,[2]=1,[4]=2,[8]=3})[olcek or 1]
      b1((o<<6)|(((indeks or 4)&7)<<3)|(taban&7))
    else
      b1((mod<<6)|((reg&7)<<3)|(taban&7))
    end
    if mod==1 then b1(yer) elseif mod==2 then i32(yer) end
    M.kazi_konum=E.kod_boy()
  end

  function M.bayrak_hazir(r,iliski,isaretsiz)
    local bk=M.bayrak
    if not bk or bk.r~=r or bk.konum~=E.kod_boy() or Y.son_isaret_konum==E.kod_boy() then return false end
    if bk.tur=='mantik' then return iliski=='==' or iliski=='!=' or not isaretsiz end
    return iliski=='==' or iliski=='!='
  end
  function M.tasi(d,s)
    if d~=s then
      local bk=M.bayrak and M.bayrak.konum==E.kod_boy() and Y.son_isaret_konum~=E.kod_boy() and M.bayrak
      M.rr(true,0x89,s,d)
      if bk then
        if bk.r==s then M.bayrak={r=d,tur=bk.tur,konum=E.kod_boy()}
        elseif bk.r~=d then M.bayrak={r=bk.r,tur=bk.tur,konum=E.kod_boy()}
        else M.bayrak=nil end
      end
    end
  end

  function M.anlik(v,r)
    kazi_kontrol(); kazi_boz(r)
    if v==0 and not M.bayrak_koru then M.rr(false,0x31,r,r)
    elseif v>=0 and v<=0xffffffff then
      local rex=0x40|((r>>3)&1); if rex~=0x40 then b1(rex) end
      b1(0xb8|(r&7)); u32(v)
    elseif v>=-2147483648 and v<0 then
      b1(r>=8 and 0x49 or 0x48); b1(0xc7); b1(0xc0|(r&7)); i32(v)
    else
      b1(r>=8 and 0x49 or 0x48); b1(0xb8|(r&7)); bytes(string.pack('<i8',v))
    end
    M.kazi_konum=E.kod_boy()
  end

  function M.sabit_mi(id)
    local t=f.d[id]
    if t and t.op=='sabit' then return t.s end
  end

  local TB=f.rsp_cerceve and 4 or 5
  M.rsp_ek=0
  function M.yuva_ofset(o) return f.yuva_taban+o+(f.rsp_cerceve and M.rsp_ek or 0) end
  function M.son_deger(ofset)
    local y=M.son_yuk
    if y and y.ofset==ofset and y.konum==E.kod_boy() and Y.son_isaret_konum~=E.kod_boy() then return y.r end
    kazi_kontrol()
    if M.rsp_ek==0 then
      for _,k in ipairs(H.kazi) do
        if M.kazi_ofset[k]==ofset then return k end
      end
    end
  end
  function M.yuva_yukle(r,ofset)
    local sr=M.son_deger(ofset)
    if sr then
      if sr==r then return end
      M.tasi(r,sr); M.son_yuk={r=r,ofset=ofset,konum=E.kod_boy()}
      if kazi_kume[r] and M.rsp_ek==0 then M.kazi_ofset[r]=ofset; M.kazi_konum=E.kod_boy() end
      return
    end
    local bk=M.bayrak and M.bayrak.konum==E.kod_boy() and Y.son_isaret_konum~=E.kod_boy() and M.bayrak
    M.mr(true,0x8b,r,TB,nil,1,ofset)
    if bk and bk.r~=r then M.bayrak={r=bk.r,tur=bk.tur,konum=E.kod_boy()} else M.bayrak=nil end
    M.son_yuk={r=r,ofset=ofset,konum=E.kod_boy()}
    if kazi_kume[r] and M.rsp_ek==0 then M.kazi_ofset[r]=ofset; M.kazi_konum=E.kod_boy() end
  end
  function M.yuva_sakla(r,ofset)
    local bk=M.bayrak and M.bayrak.konum==E.kod_boy() and Y.son_isaret_konum~=E.kod_boy() and M.bayrak
    kazi_kontrol()
    for _,k in ipairs(H.kazi) do if M.kazi_ofset[k]==ofset then M.kazi_ofset[k]=nil end end
    if M.kayitli_yuva then M.kayitli_yuva[ofset]=nil end
    M.mr(true,0x89,r,TB,nil,1,ofset)
    if bk then M.bayrak={r=bk.r,tur=bk.tur,konum=E.kod_boy()} end
    M.son_yuk={r=r,ofset=ofset,konum=E.kod_boy()}
    if kazi_kume[r] and M.rsp_ek==0 then M.kazi_ofset[r]=ofset; M.kazi_konum=E.kod_boy() end
  end
  function M.dokum_mu(id)
    if id and not f.kayit[id] then return f.dokum[id] end
  end
  function M.oku_hedef(id,d)
    local r=f.kayit[id]
    if r then M.tasi(d,r); return end
    local s=M.sabit_mi(id)
    if s then M.anlik(s,d); return end
    local dk=f.dokum[id]
    if dk then M.yuva_yukle(d,M.yuva_ofset(dk)); return end
    if f.d[id] and f.d[id].remat then M.remat_uret(f.d[id],d); return end
    M.anlik(0,d)
  end

  function M.remat_uret(t,d)
    if t.op=='yuva_adres' then
      M.mr(true,0x8d,d,TB,nil,1,M.yuva_ofset(t.ofset))
    elseif t.op=='topla' then
      M.mr(true,0x8d,d,t.remat_reg,nil,1,t.remat_imm)
    elseif t.op=='sola' then
      M.mr(true,0x8d,d,nil,t.remat_reg,1<<t.remat_imm,0)
    elseif t.op=='carp' then
      local r,sv=t.remat_reg,t.remat_imm
      local tabanli={[2]=1,[3]=2,[5]=4,[9]=8}
      if tabanli[sv] then M.mr(true,0x8d,d,r,r,tabanli[sv],0)
      else M.mr(true,0x8d,d,nil,r,sv,0) end
    else
      b1(0x48|(((d>>3)&1)<<2)); b1(0x8d); b1((0<<6)|((d&7)<<3)|5)
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),t.g}; u32(0)
    end
  end

  function M.oku(id,kazi_no)
    local r=f.kayit[id]
    if r then return r end
    local k=H.kazi[kazi_no or 1]
    local s=M.sabit_mi(id)
    if s then M.anlik(s,k); return k end
    local d=f.dokum[id]
    if d then M.yuva_yukle(k,M.yuva_ofset(d)); return k end
    if f.d[id] and f.d[id].remat then M.remat_uret(f.d[id],k); return k end
    M.anlik(0,k); return k
  end

  function M.hedef(id) return f.kayit[id] or H.kazi[1] end
  function M.hedef_bitir(id,r)
    local d=f.dokum[id] or (f.tanimda_sakla and f.tanimda_sakla[id])
    if d then M.yuva_sakla(r,M.yuva_ofset(d)) end
  end

  function M.paralel(cift)
    local kalan={}
    for _,c in ipairs(cift) do
      if c[2]~=c[1] or c[3] or c[4] or c[5] then kalan[#kalan+1]=c end
    end
    local function kaynak_r(o) return o[2] or (o[5] and o[5].remat_reg) end
    local ilerledi=true
    while #kalan>0 and ilerledi do
      ilerledi=false
      for i,c in ipairs(kalan) do
        local engel=false
        for j,o in ipairs(kalan) do if i~=j and kaynak_r(o)==c[1] then engel=true end end
        if not engel then
          if c[3]~=nil then M.anlik(c[3],c[1])
          elseif c[5] then M.remat_uret(c[5],c[1])
          elseif c[4] then M.yuva_yukle(c[1],c[4])
          else M.tasi(c[1],c[2]) end
          table.remove(kalan,i); ilerledi=true; break
        end
      end
      if not ilerledi and #kalan>0 then

        local c=kalan[1]
        for _,o in ipairs(kalan) do if kaynak_r(o) then c=o; break end end
        local s=kaynak_r(c)
        local k=H.kazi[1]
        M.tasi(k,s)
        for _,o in ipairs(kalan) do
          if o[2]==s then o[2]=k
          elseif o[5] and o[5].remat_reg==s then
            local nt={}; for kk,vv in pairs(o[5]) do nt[kk]=vv end
            nt.remat_reg=k; o[5]=nt
          end
        end
        ilerledi=true
      end
    end
  end

  function M.phi_tasi(b,s)
    local isler,ts_yaz={},{}
    local yuva_hedef,yuva_kaynak={},{}
    for _,id in ipairs(s.k) do
      local t=f.d[id]
      if t.op~='phi' then break end
      local kaynak
      for _,g in ipairs(t.girdi) do if g[1]==b then kaynak=g[2] end end
      if kaynak then
        local hd=f.kayit[id]
        local sv=M.sabit_mi(kaynak)
        local kr=f.kayit[kaynak]
        local krm=(not kr and sv==nil and f.d[kaynak] and f.d[kaynak].remat) and f.d[kaynak] or nil
        local kd=(not kr and sv==nil and not krm) and f.dokum[kaynak] or nil
        if hd then
          if kaynak~=id and f.tanimda_sakla and f.tanimda_sakla[id] then
            ts_yaz[#ts_yaz+1]={hd,f.tanimda_sakla[id]}
          end
          local ks=kd~=nil and M.yuva_ofset(kd) or nil
          if sv~=nil or krm or ks~=nil or kr~=hd then
            if ks~=nil then yuva_kaynak[ks]=true end
            local sk=kr and ('r'..kr) or (krm and krm.remat_reg and ('r'..krm.remat_reg)) or (ks~=nil and ('s'..ks)) or nil
            isler[#isler+1]={dk='r'..hd,dr=hd,sk=sk,sr=kr,ss=ks,sv=sv,rm=krm}
          end
        elseif f.dokum[id] then
          local ds=M.yuva_ofset(f.dokum[id])
          local ks=kd~=nil and M.yuva_ofset(kd) or nil
          if ks~=ds or kr or sv~=nil or krm then
            yuva_hedef[ds]=true
            if ks~=nil then yuva_kaynak[ks]=true end
            local sk=kr and ('r'..kr) or (krm and krm.remat_reg and ('r'..krm.remat_reg)) or (ks~=nil and ('s'..ks)) or nil
            isler[#isler+1]={dk='s'..ds,ds=ds,sk=sk,sr=kr,ss=ks,sv=sv,rm=krm}
          end
        end
      end
    end
    local function yuva_imm32(oa,sv)
      kazi_kontrol()
      for _,k in ipairs(H.kazi) do if M.kazi_ofset[k]==oa then M.kazi_ofset[k]=nil end end
      if M.kayitli_yuva then M.kayitli_yuva[oa]=nil end
      M.mr(true,0xc7,0,TB,nil,1,oa); i32(sv)
      M.kazi_konum=E.kod_boy()
    end
    local yuva_cakis=false
    for ds in pairs(yuva_hedef) do if yuva_kaynak[ds] then yuva_cakis=true; break end end
    if not yuva_cakis then
      local cift={}
      for _,c in ipairs(isler) do
        if c.dr then
          if c.sv~=nil then cift[#cift+1]={c.dr,nil,c.sv}
          elseif c.sr then cift[#cift+1]={c.dr,c.sr}
          elseif c.rm then cift[#cift+1]={c.dr,nil,nil,nil,c.rm}
          elseif c.ss~=nil then cift[#cift+1]={c.dr,nil,nil,c.ss}
          else cift[#cift+1]={c.dr,nil,0} end
        else
          if c.sv~=nil and c.sv>=-2147483648 and c.sv<=2147483647 then
            yuva_imm32(c.ds,c.sv)
          elseif c.sr then
            M.yuva_sakla(c.sr,c.ds)
          else
            local k=H.kazi[1]
            if c.sv~=nil then M.anlik(c.sv,k)
            elseif c.rm then M.remat_uret(c.rm,k)
            elseif c.ss~=nil then M.yuva_yukle(k,c.ss)
            else M.anlik(0,k) end
            M.yuva_sakla(k,c.ds)
          end
        end
      end
      M.paralel(cift)
    else

      local k_sakla,k_gec=H.kazi[1],H.kazi[2]
      local function uret(c)
        if c.dr then
          if c.sv~=nil then M.anlik(c.sv,c.dr)
          elseif c.rm then M.remat_uret(c.rm,c.dr)
          elseif c.ss~=nil then M.yuva_yukle(c.dr,c.ss)
          elseif c.sr then M.tasi(c.dr,c.sr)
          else M.anlik(0,c.dr) end
        else
          if c.sv~=nil and c.sv>=-2147483648 and c.sv<=2147483647 then
            yuva_imm32(c.ds,c.sv)
          elseif c.sr then
            M.yuva_sakla(c.sr,c.ds)
          else
            if c.sv~=nil then M.anlik(c.sv,k_gec)
            elseif c.rm then M.remat_uret(c.rm,k_gec)
            elseif c.ss~=nil then M.yuva_yukle(k_gec,c.ss)
            else M.anlik(0,k_gec) end
            M.yuva_sakla(k_gec,c.ds)
          end
        end
      end
      while #isler>0 do
        local ilerledi=false
        for i,c in ipairs(isler) do
          local engel=false
          for j,o in ipairs(isler) do
            if i~=j and o.sk==c.dk then engel=true; break end
          end
          if not engel then
            uret(c); table.remove(isler,i); ilerledi=true; break
          end
        end
        if not ilerledi then
          local c=isler[1]
          for _,o in ipairs(isler) do if o.sk then c=o; break end end
          local sk=c.sk
          if c.ss~=nil then M.yuva_yukle(k_sakla,c.ss)
          else M.tasi(k_sakla,c.sr or c.rm.remat_reg) end
          M.son_yuk=nil; M.kazi_ofset[k_sakla]=nil
          for _,o in ipairs(isler) do
            if o.sk==sk then
              if o.rm then
                local nt={}; for kk,vv in pairs(o.rm) do nt[kk]=vv end
                nt.remat_reg=k_sakla; o.rm=nt; o.sk='r'..k_sakla
              else
                o.sr=k_sakla; o.ss=nil; o.sk='r'..k_sakla
              end
            end
          end
        end
      end
    end
    for _,x in ipairs(ts_yaz) do M.yuva_sakla(x[1],M.yuva_ofset(x[2])) end
  end

  local degismeli={topla=true,ve=true,veya=true,xor=true,carp=true}

  function M.grup_imm(digit,r,v)
    if v>=-128 and v<=127 then
      M.rr(true,0x83,digit,r); b1(v)
    else
      M.rr(true,0x81,digit,r); i32(v)
    end
    M.kazi_konum=E.kod_boy()
  end
  function M.grup_imm_mem(w,digit,taban,indeks,olcek,yer,v)
    if v>=-128 and v<=127 then
      M.mr(w,0x83,digit,taban,indeks,olcek,yer,nil,1); b1(v)
    else
      M.mr(w,0x81,digit,taban,indeks,olcek,yer,nil,4); i32(v)
    end
    M.kazi_konum=E.kod_boy()
  end

  X.ikili_rm={topla=0x03,cikar=0x2b,ve=0x23,veya=0x0b,xor=0x33}

  function M.katlanmis_yuk(t)
    local y=t.kaynasik_yuk
    if not y then return nil end
    return f.d[y]
  end

  function M.vex3_rr(pp,opcode,reg,vvvv,rm)
    kazi_kontrol(); kazi_boz(reg); kazi_boz(vvvv)
    b1(0xc4)
    b1(((1-((reg>>3)&1))<<7)|(1<<6)|((1-((rm>>3)&1))<<5)|0x02)
    b1((1<<7)|(((~vvvv)&15)<<3)|pp)
    b1(opcode); b1(0xc0|((reg&7)<<3)|(rm&7))
    M.kazi_konum=E.kod_boy()
  end
  local bayrak_tur={ve='mantik',veya='mantik',xor='mantik',topla='arit',cikar='arit'}
  local function bayrak_kaydet(r,tur)
    if tur then M.bayrak={r=r,tur=tur,konum=E.kod_boy()} end
  end
  function M.ikili_uret(t,d)
    local op=t.op
    if t.blsr then

      local ra=M.oku(t.blsr,1)
      M.vex3_rr(0,0xf3,1,d,ra); bayrak_kaydet(d,'zf'); return
    end
    if t.andn then

      local ra=M.oku(t.andn[1],1); local rb=M.oku(t.andn[2],2)
      M.vex3_rr(0,0xf2,d,ra,rb); bayrak_kaydet(d,'mantik'); return
    end
    if t.bitop then

      local opc,xid,kid=t.bitop[1],t.bitop[2],t.bitop[3]
      local rk
      if f.kayit[kid]==d then
        rk=H.kazi[2]; M.tasi(rk,d)
      else
        rk=M.oku(kid,2)
      end
      M.oku_hedef(xid,d)
      M.rr(true,opc,rk,d); return
    end
    local yuk=M.katlanmis_yuk(t)
    if yuk and (X.ikili_rm[op] or op=='carp') then
      local opc=(op=='carp') and 0x0faf or X.ikili_rm[op]
      local rn,ri,olcek,yer=M.adres_kur(yuk,3,2)
      if d~=rn and d~=ri then
        M.oku_hedef(t.a,d)
        M.mr(true,opc,d,rn,ri,olcek,yer)
      else

        local k=H.kazi[2]
        if k==rn or k==ri then k=H.kazi[3] end
        M.mr(true,0x8b,k,rn,ri,olcek,yer)
        M.oku_hedef(t.a,d)
        if op=='carp' then M.rr(true,0x0faf,d,k)
        else M.rr(true,X.ikili[op],k,d) end
      end
      bayrak_kaydet(d,bayrak_tur[op]); return
    end
    local sv=M.sabit_mi(t.b)
    local oa,ob=M.dokum_mu(t.a),M.dokum_mu(t.b)
    if op=='ve' and sv then
      if sv==0xffffffff then
        if oa then M.mr(false,0x8b,d,TB,nil,1,M.yuva_ofset(oa))
        else M.rr(false,0x89,M.oku(t.a,1),d) end
        return
      elseif sv==0xff then
        if oa then M.mr(false,0x0fb6,d,TB,nil,1,M.yuva_ofset(oa))
        else
          local ra=M.oku(t.a,1)
          if ra<4 then M.rr(false,0x0fb6,d,ra) else M.rr(true,0x0fb6,d,ra) end
        end
        return
      elseif sv==0xffff then
        if oa then M.mr(false,0x0fb7,d,TB,nil,1,M.yuva_ofset(oa))
        else M.rr(false,0x0fb7,d,M.oku(t.a,1)) end
        return
      end
    end

    if op=='topla' and not yuk then
      if sv and sv>=-2147483648 and sv<=2147483647 and sv~=0 then
        if f.kayit[t.a]==d then M.grup_imm(0,d,sv); bayrak_kaydet(d,'arit'); return
        elseif oa then M.yuva_yukle(d,M.yuva_ofset(oa)); M.grup_imm(0,d,sv); bayrak_kaydet(d,'arit'); return
        else M.mr(true,0x8d,d,M.oku(t.a,1),nil,1,sv); return end
      elseif not sv and f.kayit[t.a] and f.kayit[t.b] then
        local ra,rb=f.kayit[t.a],f.kayit[t.b]
        if d~=ra and d~=rb then M.mr(true,0x8d,d,ra,rb,1,0); return end
      end
    end

    if op=='carp' and sv and not oa then
      local tabanli={[2]=1,[3]=2,[5]=4,[9]=8}
      local tabansiz={[4]=4,[8]=8}
      if sv==2 and f.kayit[t.a]==d then
        M.rr(true,0x01,d,d); bayrak_kaydet(d,'arit'); return
      elseif tabanli[sv] then
        local ra=M.oku(t.a,1)
        M.mr(true,0x8d,d,ra,ra,tabanli[sv],0); return
      elseif tabansiz[sv] and f.kayit[t.a] and d~=f.kayit[t.a] then
        local ra=f.kayit[t.a]
        M.mr(true,0x8d,d,nil,ra,tabansiz[sv],0); return
      end
    end
    if op=='sola' and sv and sv>=1 and sv<=3 and f.kayit[t.a] and d~=f.kayit[t.a] then
      M.mr(true,0x8d,d,nil,f.kayit[t.a],1<<sv,0); return
    end
    if op=='sola' or op=='saga' then
      local digit=(op=='sola') and 4 or (t.isaretsiz and 5 or 7)
      if sv then
        M.oku_hedef(t.a,d); M.rr(true,0xc1,digit,d); b1(sv&63); M.kazi_konum=E.kod_boy()
      elseif H.bmi2 then

        local ra=M.oku(t.a,1); local rb=M.oku(t.b,2)
        M.vex3_rr(op=='sola' and 1 or (t.isaretsiz and 3 or 2),0xf7,d,rb,ra)
      else
        local rb=M.oku(t.b,2); M.tasi(1,rb)
        M.oku_hedef(t.a,d); M.rr(true,0xd3,digit,d)
      end
      return
    end
    if op=='carp' then
      if sv and sv>0 and sv<=4611686018427387904 and (sv&(sv-1))==0 then
        local k=0; while (1<<k)~=sv do k=k+1 end
        M.oku_hedef(t.a,d); M.rr(true,0xc1,4,d); b1(k); M.kazi_konum=E.kod_boy(); return
      end
      if sv and sv>=-128 and sv<=127 then
        if oa then M.mr(true,0x6b,d,TB,nil,1,M.yuva_ofset(oa)); b1(sv); M.kazi_konum=E.kod_boy(); return end
        M.rr(true,0x6b,d,M.oku(t.a,1)); b1(sv); M.kazi_konum=E.kod_boy(); return
      end
      if sv and sv>=-2147483648 and sv<=2147483647 then
        if oa then M.mr(true,0x69,d,TB,nil,1,M.yuva_ofset(oa)); i32(sv); M.kazi_konum=E.kod_boy(); return end
        M.rr(true,0x69,d,M.oku(t.a,1)); i32(sv); M.kazi_konum=E.kod_boy(); return
      end
      if ob then M.oku_hedef(t.a,d); M.mr(true,0x0faf,d,TB,nil,1,M.yuva_ofset(ob)); return end
      if oa then M.oku_hedef(t.b,d); M.mr(true,0x0faf,d,TB,nil,1,M.yuva_ofset(oa)); return end
      local ra=M.oku(t.a,1); local rb=M.oku(t.b,2)
      if d==rb then M.rr(true,0x0faf,d,ra)
      else M.tasi(d,ra); M.rr(true,0x0faf,d,rb) end
      return
    end
    if sv and sv>=-2147483648 and sv<=2147483647 and X.ikili_imm[op] then
      M.oku_hedef(t.a,d); M.grup_imm(X.ikili_imm[op],d,sv); bayrak_kaydet(d,bayrak_tur[op]); return
    end
    if ob and X.ikili_rm[op] then
      M.oku_hedef(t.a,d); M.mr(true,X.ikili_rm[op],d,TB,nil,1,M.yuva_ofset(ob)); bayrak_kaydet(d,bayrak_tur[op]); return
    end
    if oa and degismeli[op] and X.ikili_rm[op] then
      M.oku_hedef(t.b,d); M.mr(true,X.ikili_rm[op],d,TB,nil,1,M.yuva_ofset(oa)); bayrak_kaydet(d,bayrak_tur[op]); return
    end
    if oa and not degismeli[op] and f.kayit[t.b] and d~=f.kayit[t.b] then
      M.yuva_yukle(d,M.yuva_ofset(oa)); M.rr(true,X.ikili[op],f.kayit[t.b],d); bayrak_kaydet(d,bayrak_tur[op]); return
    end
    if not f.kayit[t.a] and M.sabit_mi(t.a) and d~=f.kayit[t.b] then
      M.oku_hedef(t.a,d); M.rr(true,X.ikili[op],M.oku(t.b,2),d); bayrak_kaydet(d,bayrak_tur[op]); return
    end
    local ra=M.oku(t.a,1)
    local rb=M.oku(t.b,2)
    if d==ra then M.rr(true,X.ikili[op],rb,d)
    elseif d==rb and degismeli[op] then M.rr(true,X.ikili[op],ra,d)
    elseif d==rb then
      local k=H.kazi[3]; M.tasi(k,ra); M.rr(true,X.ikili[op],rb,k); M.tasi(d,k)
      bayrak_kaydet(d,bayrak_tur[op]); return
    else M.tasi(d,ra); M.rr(true,X.ikili[op],rb,d) end
    bayrak_kaydet(d,bayrak_tur[op])
  end

  function M.tst_uret(vid)
    local v=f.d[vid]
    local yuk=M.katlanmis_yuk(v)
    if yuk then
      local rn,ri,olcek,yer=M.adres_kur(yuk,3,2)
      local m=M.sabit_mi(v.a)
      if m and m>=0 and m<=0xffffffff then
        M.mr(false,0xf7,0,rn,ri,olcek,yer,nil,4); u32(m); M.kazi_konum=E.kod_boy()
      elseif m and m>=-2147483648 and m<=2147483647 then
        M.mr(true,0xf7,0,rn,ri,olcek,yer,nil,4); i32(m); M.kazi_konum=E.kod_boy()
      else
        local ra=M.oku(v.a,1)
        M.mr(true,0x85,ra,rn,ri,olcek,yer)
      end
      return
    end
    local m=M.sabit_mi(v.b)
    local oa,ob=M.dokum_mu(v.a),M.dokum_mu(v.b)
    if m and m>=0 and m<=0xffffffff then
      local sr=oa and M.son_deger(M.yuva_ofset(oa))
      if oa and not sr then M.mr(false,0xf7,0,TB,nil,1,M.yuva_ofset(oa)); u32(m)
      else M.rr(false,0xf7,0,sr or M.oku(v.a,1)); u32(m) end
      M.kazi_konum=E.kod_boy()
    elseif m and m>=-2147483648 and m<=2147483647 then
      local sr=oa and M.son_deger(M.yuva_ofset(oa))
      if oa and not sr then M.mr(true,0xf7,0,TB,nil,1,M.yuva_ofset(oa)); i32(m)
      else M.rr(true,0xf7,0,sr or M.oku(v.a,1)); i32(m) end
      M.kazi_konum=E.kod_boy()
    elseif oa and f.kayit[v.b] then
      local sr=M.son_deger(M.yuva_ofset(oa))
      if sr then M.rr(true,0x85,f.kayit[v.b],sr)
      else M.mr(true,0x85,f.kayit[v.b],TB,nil,1,M.yuva_ofset(oa)) end
    elseif f.kayit[v.a] and ob then
      local sr=M.son_deger(M.yuva_ofset(ob))
      if sr then M.rr(true,0x85,sr,f.kayit[v.a])
      else M.mr(true,0x85,f.kayit[v.a],TB,nil,1,M.yuva_ofset(ob)) end
    else M.rr(true,0x85,M.oku(v.b,2),M.oku(v.a,1)) end
  end

  function M.kiyas_uret(t)
    if t.tst_bit then

      local ra=M.oku(t.tst_bit[1],1); local rb=M.oku(t.tst_bit[2],2)
      M.rr(true,0x0fa3,rb,ra)
      return (t.iliski=='==') and 0x3 or 0x2
    end
    if t.tst then

      M.tst_uret(t.tst)
      return (t.isaretsiz and X.kosul_u or X.kosul)[t.iliski]
    end
    local yuk=M.katlanmis_yuk(t)
    if yuk then
      if t.kaynasik_yuk_a then
        local sv=M.sabit_mi(t.b)
        if sv then
          local rn,ri,olcek,yer=M.adres_kur(yuk,3,2)
          if yuk.bit==64 then M.grup_imm_mem(true,7,rn,ri,olcek,yer,sv)
          elseif yuk.bit==32 then M.grup_imm_mem(false,7,rn,ri,olcek,yer,sv)
          else M.mr(false,0x80,7,rn,ri,olcek,yer,nil,1); b1(sv&0xff) end
        else
          local rb=M.oku(t.b,1)
          local rn,ri,olcek,yer=M.adres_kur(yuk,3,2)
          M.mr(true,0x39,rb,rn,ri,olcek,yer)
        end
      else
        local ra=M.oku(t.a,1)
        local rn,ri,olcek,yer=M.adres_kur(yuk,3,2)
        M.mr(true,0x3b,ra,rn,ri,olcek,yer)
      end
      return (t.isaretsiz and X.kosul_u or X.kosul)[t.iliski]
    end
    local sv=M.sabit_mi(t.b)
    local oa,ob=M.dokum_mu(t.a),M.dokum_mu(t.b)
    if sv and sv>=-2147483648 and sv<=2147483647 then
      local sr=oa and M.son_deger(M.yuva_ofset(oa))
      if oa and not sr then
        M.grup_imm_mem(true,7,TB,nil,1,M.yuva_ofset(oa),sv)
      else
        local ra=sr or M.oku(t.a,1)
        if sv==0 then
          if not M.bayrak_hazir(ra,t.iliski,t.isaretsiz) then M.rr(true,0x85,ra,ra) end
        else M.grup_imm(7,ra,sv) end
      end
    elseif f.kayit[t.a] and ob then
      local sr=M.son_deger(M.yuva_ofset(ob))
      if sr then M.rr(true,0x39,sr,f.kayit[t.a])
      else M.mr(true,0x3b,f.kayit[t.a],TB,nil,1,M.yuva_ofset(ob)) end
    elseif oa and f.kayit[t.b] then
      local sr=M.son_deger(M.yuva_ofset(oa))
      if sr then M.rr(true,0x39,f.kayit[t.b],sr)
      else M.mr(true,0x39,f.kayit[t.b],TB,nil,1,M.yuva_ofset(oa)) end
    elseif oa and ob then
      local ra=M.oku(t.a,1)
      local sb=M.son_deger(M.yuva_ofset(ob))
      if sb then M.rr(true,0x39,sb,ra)
      else M.mr(true,0x3b,ra,TB,nil,1,M.yuva_ofset(ob)) end
    else
      local ra=M.oku(t.a,1)
      M.rr(true,0x39,M.oku(t.b,2),ra)
    end
    return (t.isaretsiz and X.kosul_u or X.kosul)[t.iliski]
  end

  function M.setcc(c,d)
    kazi_kontrol(); kazi_boz(d)
    if d<4 then
      b1(0x0f); b1(0x90|c); b1(0xc0|d)
      M.kazi_konum=E.kod_boy()
      M.rr(false,0x0fb6,d,d)
    else
      local rex=0x40|((d>>3)&1)
      b1(rex); b1(0x0f); b1(0x90|c); b1(0xc0|(d&7))
      M.kazi_konum=E.kod_boy()
      M.rr(true,0x0fb6,d,d)
    end
  end

  function M.genislet_uret(t,d)
    local oa=M.dokum_mu(t.a)
    if oa and not M.son_deger(M.yuva_ofset(oa)) then
      local o=M.yuva_ofset(oa)
      if t.bit==64 then M.yuva_yukle(d,o); return end
      if t.bit==32 then
        if t.isaretli then M.mr(true,0x63,d,TB,nil,1,o) else M.mr(false,0x8b,d,TB,nil,1,o) end
      elseif t.bit==16 then M.mr(t.isaretli,t.isaretli and 0x0fbf or 0x0fb7,d,TB,nil,1,o)
      else M.mr(t.isaretli,t.isaretli and 0x0fbe or 0x0fb6,d,TB,nil,1,o) end
      return
    end
    local ra=M.oku(t.a,1)
    if t.bit==64 then M.tasi(d,ra); return end
    if t.bit==32 then
      if t.isaretli then M.rr(true,0x63,d,ra) else M.rr(false,0x89,ra,d) end
    elseif t.bit==16 then M.rr(t.isaretli,t.isaretli and 0x0fbf or 0x0fb7,d,ra)
    else
      if not t.isaretli and ra<4 then M.rr(false,0x0fb6,d,ra)
      else
        kazi_kontrol(); kazi_boz(d)
        local rex=0x48|(((d>>3)&1)<<2)|((ra>>3)&1)
        b1(rex); b1(0x0f); b1(t.isaretli and 0xbe or 0xb6); b1(0xc0|((d&7)<<3)|(ra&7))
        M.kazi_konum=E.kod_boy()
      end
    end
  end

  function M.adres_kur(t,kb,ki)
    kb=kb or 1; ki=ki or 2
    local taban=t.a
    local ofset=t.ofset or 0
    local indeks=t.c
    local tt=f.d[taban]
    if t.genel and not indeks then return 'rip',nil,1,{g=t.genel.g,ofset=ofset} end
    if tt.op=='yuva_adres' and not f.kayit[taban] and not f.dokum[taban] then
      return TB,(indeks and M.oku(indeks,ki) or nil),
             t.olcek or 1,M.yuva_ofset(tt.ofset)+ofset
    end
    local rn=M.oku(taban,kb)
    local ri=indeks and M.oku(indeks,ki) or nil
    return rn,ri,t.olcek or 1,ofset
  end

  function M.yukle_uret(t,d)
    local rn,ri,olcek,yer=M.adres_kur(t,1,2)
    local bit=t.bit
    if bit==64 then M.mr(true,0x8b,d,rn,ri,olcek,yer)
    elseif bit==32 then
      if t.isaretli then M.mr(true,0x63,d,rn,ri,olcek,yer)
      else M.mr(false,0x8b,d,rn,ri,olcek,yer) end
    elseif bit==16 then M.mr(t.isaretli,t.isaretli and 0x0fbf or 0x0fb7,d,rn,ri,olcek,yer)
    else M.mr(t.isaretli,t.isaretli and 0x0fbe or 0x0fb6,d,rn,ri,olcek,yer) end
  end

  function M.sakla_uret(t)
    local rn,ri,olcek,yer=M.adres_kur(t,1,2)
    local bit=t.bit
    local sv=not f.kayit[t.b] and M.sabit_mi(t.b)
    if sv then
      if bit==64 and sv>=-2147483648 and sv<=2147483647 then
        M.mr(true,0xc7,0,rn,ri,olcek,yer,nil,4); i32(sv); M.kazi_konum=E.kod_boy(); return
      elseif bit==32 then
        M.mr(false,0xc7,0,rn,ri,olcek,yer,nil,4); u32(sv&0xffffffff); M.kazi_konum=E.kod_boy(); return
      elseif bit==16 then
        b1(0x66); M.mr(false,0xc7,0,rn,ri,olcek,yer,nil,2); b1(sv&0xff); b1((sv>>8)&0xff); M.kazi_konum=E.kod_boy(); return
      elseif bit==8 then
        M.mr(false,0xc6,0,rn,ri,olcek,yer,nil,1); b1(sv&0xff); M.kazi_konum=E.kod_boy(); return
      end
    end
    local rv=M.oku(t.b,3)
    if bit==64 then M.mr(true,0x89,rv,rn,ri,olcek,yer)
    elseif bit==32 then M.mr(false,0x89,rv,rn,ri,olcek,yer)
    elseif bit==16 then b1(0x66); M.mr(false,0x89,rv,rn,ri,olcek,yer)
    else

      M.mr(false,0x88,rv,rn,ri,olcek,yer,rv>=4 and rv<8)
    end
  end

  function M.bol_uret(t,d)
    local isaretsiz=t.isaretsiz
    local ra=M.oku(t.a,1)
    local k=H.kazi[2]
    M.tasi(k,M.oku(t.b,2))
    M.tasi(0,ra)
    local son=E.label()
    if not isaretsiz then
      local normal=E.label()
      M.grup_imm(7,k,-1)
      E.kosul_dal64(normal,X.kosul['!='])
      if t.op=='bol' then M.rr(true,0xf7,3,0)
      else M.rr(false,0x31,0,0) end
      if t.op=='kalan' then M.tasi(2,0) end
      E.jump(son); E.mark(normal)
      b1(0x48); b1(0x99)
      M.rr(true,0xf7,7,k)
    else
      M.rr(false,0x31,2,2)
      M.rr(true,0xf7,6,k)
    end
    E.mark(son)
    M.tasi(d,(t.op=='bol') and 0 or 2)
  end

  function M.carp_yuksek_uret(t,d,isaretli)
    local ra,rb=M.oku(t.a,1),M.oku(t.b,2)
    if ra~=0 and rb==0 then ra,rb=rb,ra end
    local k=rb
    if rb==0 or rb==2 then k=H.kazi[2]; M.tasi(k,rb) end
    M.tasi(0,ra)
    M.rr(true,0xf7,isaretli and 5 or 4,k)
    M.tasi(d,2)
  end

  function M.atomik_uret(t,d)
    local rn=M.oku(t.a,1)
    local alt=t.alt
    if alt=='atomik_oku' then M.mr(true,0x8b,d,rn,nil,1,0); return end
    local rv=M.oku(t.b,2)
    local k=H.kazi[3]
    if alt=='atomik_yaz' then

      M.mr(true,0x89,rv,rn,nil,1,0); M.tasi(d,rv); return
    end
    if alt=='atomik_ekle' then
      M.tasi(k,rv); b1(0xf0); M.mr(true,0x0fc1,k,rn,nil,1,0); M.tasi(d,k); return
    end
    local rc=M.oku(t.c,3)
    if rc==0 then M.tasi(H.kazi[3],0); rc=H.kazi[3] end
    M.tasi(0,rv)
    b1(0xf0); M.mr(true,0x0fb1,rc,rn,nil,1,0)
    M.tasi(d,0)
  end

  function M.float_uret(t,d)
    local ft=t.ft or 'f64'
    local ra=M.oku(t.a,1)

    b1(0x66); b1(0x48|(((ra>>3)&1))); b1(0x0f); b1(0x6e); b1(0xc0|(0<<3)|(ra&7))
    if t.op=='fkarekok' then
      hex(ft=='f32' and 'f3 0f 51 c0' or 'f2 0f 51 c0')
    elseif t.op=='fters' then
      M.tasi(d,ra)
      b1(0x48|((d>>3)&1));b1(0x0f);b1(0xba);b1(0xf8|(d&7));b1(ft=='f32' and 31 or 63)
      return
    else
      local rb=M.oku(t.b,2)
      b1(0x66); b1(0x48|(((rb>>3)&1))); b1(0x0f); b1(0x6e); b1(0xc0|(1<<3)|(rb&7))
      if t.op=='fkiyas' then
        hex(ft=='f32' and '0f 2e c1' or '66 0f 2e c1')
        local c=({['==']=0x94,['!=']=0x95,['<']=0x92,['<=']=0x96,['>']=0x97,['>=']=0x93})[t.iliski]
        b1(0x41);b1(0x0f);b1(c);b1(0xc2)
        if t.iliski=='!=' then hex('41 0f 9a c3 45 08 da')
        elseif t.iliski=='==' or t.iliski=='<' or t.iliski=='<=' then hex('41 0f 9b c3 45 20 da') end
        M.rr(true,0x0fb6,d,10);return
      end
      hex(ft=='f32' and 'f3 0f' or 'f2 0f')
      b1(({ftopla=0x58,fcikar=0x5c,fcarp=0x59,fbol=0x5e})[t.op]); b1(0xc1)
    end
    b1(0x66); b1(0x48|((d>>3)&1)); b1(0x0f); b1(0x7e); b1(0xc0|(0<<3)|(d&7))
  end

  function M.donusum_uret(t,d)
    local ra=M.oku(t.a,1)
    local function into(r,v)
      b1(0x66);b1(0x48|((r>>3)&1));b1(0x0f);b1(0x6e);b1(0xc0|(v<<3)|(r&7))
    end
    local function out()
      b1(0x66);b1(0x48|((d>>3)&1));b1(0x0f);b1(0x7e);b1(0xc0|(d&7))
    end
    into(ra,0)
    if t.op=='f2f' then
      hex(t.hf=='f32' and 'f2 0f 5a c0' or 'f3 0f 5a c0');out()
    elseif t.op=='i2f' then
      local function convert(r)
        b1(t.hf=='f32' and 0xf3 or 0xf2);b1(0x48|((r>>3)&1));b1(0x0f);b1(0x2a);b1(0xc0|(r&7))
      end
      local normal,done=E.label(),E.label()
      if t.isaretsiz then
        M.rr(true,0x85,ra,ra);E.kosul_dal64(normal,X.kosul['>='])

        M.tasi(10,ra);M.tasi(11,ra);M.grup_imm(4,11,1)
        M.rr(true,0xd1,5,10);M.rr(true,0x09,11,10);convert(10)
        hex(t.hf=='f32' and 'f3 0f 58 c0' or 'f2 0f 58 c0')
        E.jump(done);E.mark(normal)
      end
      convert(ra);E.mark(done);out()
    else
      local invalid,done=E.label(),E.label()
      local function bound(v)
        local bits=string.unpack(t.kf=='f32' and '<I4' or '<i8',string.pack(t.kf=='f32' and '<f' or '<d',v))
        M.anlik(bits,10);into(10,1)
        hex(t.kf=='f32' and '0f 2e c1' or '66 0f 2e c1')
      end
      local function convert()
        b1(t.kf=='f32' and 0xf3 or 0xf2);b1(0x48|(((d>>3)&1)<<2));b1(0x0f);b1(0x2c);b1(0xc0|((d&7)<<3))
      end
      bound(t.isaretsiz and 18446744073709551616.0 or 9223372036854775808.0)
      E.kosul_dal64(invalid,3);E.kosul_dal64(invalid,10)
      bound(t.isaretsiz and 0.0 or -9223372036854775808.0);E.kosul_dal64(invalid,2)
      if t.isaretsiz then
        local normal=E.label()
        bound(9223372036854775808.0);E.kosul_dal64(normal,2)
        hex(t.kf=='f32' and 'f3 0f 5c c1' or 'f2 0f 5c c1');convert()
        b1(0x48|((d>>3)&1));b1(0x0f);b1(0xba);b1(0xe8|(d&7));b1(63)
        E.jump(done);E.mark(normal)
      end
      convert();E.jump(done);E.mark(invalid);hex('0f 0b');E.mark(done)
    end
  end

  function M.kaydet(t)
    local L=f.cagri_kaydet and f.cagri_kaydet[t.konum]
    if L then
      for _,x in ipairs(L) do
        local oa=M.yuva_ofset(x[2])
        if x[4]~=false and not (M.kayitli_yuva and x[3] and M.kayitli_yuva[oa]==x[3]) then
          M.yuva_sakla(x[1],oa)
          if M.kayitli_yuva and x[3] then M.kayitli_yuva[oa]=x[3] end
        end
      end
    end
    return L
  end
  function M.geri_yukle(L)
    if L then
      for _,x in ipairs(L) do
        if x[5]~=false then M.yuva_yukle(x[1],M.yuva_ofset(x[2])) end
      end
    end
  end
  function M.cagri_uret(t,d)
    local L=M.kaydet(t)
    M.cagri_uret_ic(t,d)
    M.geri_yukle(L)
  end
  function M.cagri_uret_ic(t,d)
    local n=#t.args
    local reg=H.abi
    local kayitli=math.min(#reg,n)
    local tasma=math.max(0,n-#reg)

    local golge=0
    if not f.rsp_cerceve then golge=((H.golge or 0)+tasma*8+15)//16*16 end
    local hedef_r
    if t.dolayli then hedef_r=H.kazi[2]; M.tasi(hedef_r,M.oku(t.dolayli,3)) end
    if golge>0 then M.grup_imm(5,4,golge) end
    for i=#reg+1,n do
      local r=M.oku(t.args[i],1)
      M.mr(true,0x89,r,4,nil,1,(H.golge or 0)+(i-#reg-1)*8)
    end
    local cift={}
    for i=1,kayitli do
      local a=t.args[i]
      local sv=M.sabit_mi(a)
      if sv then cift[#cift+1]={reg[i],nil,sv}
      elseif f.kayit[a] then cift[#cift+1]={reg[i],f.kayit[a]}
      elseif f.d[a].remat then cift[#cift+1]={reg[i],nil,nil,nil,f.d[a]}
      else cift[#cift+1]={reg[i],nil,nil,M.yuva_ofset(f.dokum[a])} end
    end
    M.paralel(cift)
    if t.dis then
      local y=E.builtins[t.dis]
      if t.abi=='float64' then
        for i=1,kayitli do
          local r=reg[i]
          b1(0x66); b1(0x48|(((r>>3)&1))); b1(0x0f); b1(0x6e); b1(0xc0|((i-1)<<3)|(r&7))
        end
      end
      E.external(y[1])
      if t.abi=='float64' then hex('66 48 0f 7e c0')
      elseif t.abi=='int' then hex('48 98')
      elseif t.abi=='void' then hex('31 c0') end
      E.normalize(y[4],0)
    elseif t.dolayli then
      M.rr(false,0xff,2,hedef_r)
    else
      E.jump(E.entries[t.ad],false,true)
    end
    if golge>0 then M.grup_imm(0,4,golge) end
    M.tasi(d,0)
  end

  function M.ic_uret(t,d)
    local L=M.kaydet(t)
    M.ic_uret_ic(t,d)
    M.geri_yukle(L)
  end
  function M.ic_uret_ic(t,d)
    local dugum=t.dugum
    if H.ic_bozan and H.ic_bozan[t.ad] then

      local yeni={'call',dugum[2],{},type=dugum.type,yb_hazir=true}
      for k,v in pairs(dugum) do if type(k)=='string' then yeni[k]=v end end
      local regs={0,1,2,8}
      local cift={}
      for i,a in ipairs(t.args) do
        local sv=M.sabit_mi(a)
        if sv then yeni[3][i]={'num',sv,type=dugum[3][i].type}; cift[#cift+1]={regs[i],nil,sv}
        else
          yeni[3][i]={'ybreg',regs[i],type=dugum[3][i].type}
          if f.kayit[a] then cift[#cift+1]={regs[i],f.kayit[a]}
          elseif f.d[a].remat then cift[#cift+1]={regs[i],nil,nil,nil,f.d[a]}
          else cift[#cift+1]={regs[i],nil,nil,M.yuva_ofset(f.dokum[a])} end
        end
      end
      M.paralel(cift)
      E.generate(yeni)
      M.tasi(d,0)
      return
    end
    if Y.x64_ic_hizli and Y.x64_dilim[t.ad] then

      local n=#t.args; local boy=16*n
      local stub_ek=(Y.simd_stub and Y.x64_stub_dilim[t.ad]) and 16 or 0
      local yeni={'call',dugum[2],{},type=dugum.type,x64_hazir=true}
      for k,v in pairs(dugum) do if type(k)=='string' then yeni[k]=v end end
      M.grup_imm(5,4,boy+stub_ek)
      M.rsp_ek=boy+stub_ek
      for i,a in ipairs(t.args) do
        local sv=M.sabit_mi(a)
        local ft=dugum[3][i].type=='f32' or dugum[3][i].type=='f64'
        local r
        if sv and not ft then yeni[3][i]={'num',sv,type=dugum[3][i].type}; M.anlik(sv,H.kazi[1]); r=H.kazi[1]
        else yeni[3][i]={'ybslot',type=dugum[3][i].type,ad=dugum[2]}; r=M.oku(a,1) end
        M.mr(true,0x89,r,4,nil,1,16*(n-i))
      end
      M.rsp_ek=0
      E.generate(yeni)
      M.tasi(d,0)
      return
    end
    local yeni={'call',dugum[2],{},type=dugum.type}
    for k,v in pairs(dugum) do if type(k)=='string' then yeni[k]=v end end

    for i,a in ipairs(t.args) do
      local sv=M.sabit_mi(a)
      if sv and dugum[3][i].type~='f32' and dugum[3][i].type~='f64' then
        yeni[3][i]={'num',sv,type=dugum[3][i].type}
      else
        local r=M.oku(a,1)
        M.yuva_sakla(r,M.yuva_ofset(t.yuvalar[i]))
        yeni[3][i]={'ybyuva',M.yuva_ofset(t.yuvalar[i]),type=dugum[3][i].type}
      end
    end
    E.generate(yeni)
    M.tasi(d,0)
  end

  function M.swar(d,ra,sabitler)
    M.tasi(d,ra)
    local k1,k2=H.kazi[2],H.kazi[3]

    M.tasi(k1,d); M.rr(true,0xc1,5,k1); b1(1)
    M.anlik(sabitler[1],k2); M.rr(true,0x21,k2,k1); M.rr(true,0x29,k1,d)
    M.tasi(k1,d); M.rr(true,0xc1,5,k1); b1(2)
    M.anlik(sabitler[2],k2); M.rr(true,0x21,k2,d); M.rr(true,0x21,k2,k1)
    M.rr(true,0x01,k1,d)
    M.tasi(k1,d); M.rr(true,0xc1,5,k1); b1(4); M.rr(true,0x01,k1,d)
    M.anlik(sabitler[3],k2); M.rr(true,0x21,k2,d)
    M.anlik(sabitler[4],k2); M.rr(true,0x0faf,d,k2)
    M.rr(true,0xc1,5,d); b1(56)
  end

  function M.bit_ters_uret(d,ra)
    M.tasi(d,ra)
    local k1,k2=H.kazi[2],H.kazi[3]
    for _,v in ipairs({{1,0x5555555555555555},{2,0x3333333333333333},{4,0x0f0f0f0f0f0f0f0f}}) do
      M.tasi(k1,d); M.rr(true,0xc1,5,k1); b1(v[1])
      M.anlik(v[2],k2)
      M.rr(true,0x21,k2,k1); M.rr(true,0x21,k2,d)
      M.rr(true,0xc1,4,d); b1(v[1])
      M.rr(true,0x09,k1,d)
    end
    local rex=(d>=8 and 0x49 or 0x48); b1(rex); b1(0x0f); b1(0xc8|(d&7))
  end

  function M.komut(t,b)
    local op=t.op
    if op=='sabit' then
      if f.kayit[t.id] then
        M.anlik(t.s,f.kayit[t.id])
        if f.tanimda_sakla and f.tanimda_sakla[t.id] then
          M.yuva_sakla(f.kayit[t.id],M.yuva_ofset(f.tanimda_sakla[t.id]))
        end
      end
      return
    end
    if op=='phi' or op=='param' or t.kaynasik or t.remat then return end
    local d=M.hedef(t.id)
    if X.ikili[op] or op=='carp' or op=='sola' or op=='saga' then M.ikili_uret(t,d)
    elseif op=='bol' or op=='kalan' then M.bol_uret(t,d)
    elseif op=='kiyas' then M.setcc(M.kiyas_uret(t),d)
    elseif op=='sec' then

      local c
      if t.kaynasik_kiyas then
        local k=f.d[t.kaynasik_kiyas]
        if t.bayrak_yeniden then
          c=k.tst_bit and ((k.iliski=='==') and 0x3 or 0x2) or (k.isaretsiz and X.kosul_u or X.kosul)[k.iliski]
        else c=M.kiyas_uret(k) end
      elseif t.tst_bit then
        local ra=M.oku(t.tst_bit[1],1); local rb=M.oku(t.tst_bit[2],2)
        M.rr(true,0x0fa3,rb,ra); c=0x2
      elseif t.tst then
        M.tst_uret(t.tst); c=X.kosul['!=']
      else
        local oa=M.dokum_mu(t.a)
        local sr=oa and M.son_deger(M.yuva_ofset(oa))
        if oa and not sr then M.grup_imm_mem(true,7,TB,nil,1,M.yuva_ofset(oa),0)
        else local rc=sr or M.oku(t.a,1); if not M.bayrak_hazir(rc,'!=',false) then M.rr(true,0x85,rc,rc) end end
        c=X.kosul['!=']
      end
      M.bayrak_koru=true
      local rb,rc=f.kayit[t.b],f.kayit[t.c]
      local ob,oc=M.dokum_mu(t.b),M.dokum_mu(t.c)
      if rb and d==rb and d~=rc then
        local sr=oc and M.son_deger(M.yuva_ofset(oc))
        if oc and not sr then M.mr(true,0x0f40|X.ters[c],d,TB,nil,1,M.yuva_ofset(oc))
        else M.rr(true,0x0f40|X.ters[c],d,sr or M.oku(t.c,2)) end
      elseif rc and d==rc and d~=rb then
        local sr=ob and M.son_deger(M.yuva_ofset(ob))
        if ob and not sr then M.mr(true,0x0f40|c,d,TB,nil,1,M.yuva_ofset(ob))
        else M.rr(true,0x0f40|c,d,sr or M.oku(t.b,3)) end
      elseif rb==nil or d~=rb then
        M.oku_hedef(t.c,d)
        local sr=ob and M.son_deger(M.yuva_ofset(ob))
        if ob and not sr then M.mr(true,0x0f40|c,d,TB,nil,1,M.yuva_ofset(ob))
        else local rx=sr or M.oku(t.b,3); if d~=rx then M.rr(true,0x0f40|c,d,rx) end end
      end
      M.bayrak_koru=false
    elseif op=='genislet' then M.genislet_uret(t,d)
    elseif op=='tersle' then M.oku_hedef(t.a,d); M.rr(true,0xf7,3,d); bayrak_kaydet(d,'arit')
    elseif op=='bitnot' then M.oku_hedef(t.a,d); M.rr(true,0xf7,2,d)
    elseif op=='yukle' then M.yukle_uret(t,d)
    elseif op=='sakla' then M.sakla_uret(t); return
    elseif op=='yuva_adres' then M.mr(true,0x8d,d,TB,nil,1,M.yuva_ofset(t.ofset))
    elseif op=='genel_adres' then
      b1(0x48|(((d>>3)&1)<<2)); b1(0x8d); b1((0<<6)|((d&7)<<3)|5)
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),t.g}; u32(0)
    elseif op=='islev_adres' then
      b1(0x48|(((d>>3)&1)<<2)); b1(0x8d); b1((0<<6)|((d&7)<<3)|5)
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),{text_label=E.entries[t.ad]}}; u32(0)
    elseif op=='metin' then
      local l=E.label(); E.data[#E.data+1]={l,t.s..'\0'}
      b1(0x48|(((d>>3)&1)<<2)); b1(0x8d); b1((0<<6)|((d&7)<<3)|5)
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),{text_label=l}}; u32(0)
    elseif op=='cagri' then M.cagri_uret(t,d)
    elseif op=='ic' then M.ic_uret(t,d)
    elseif op=='atomik' then M.atomik_uret(t,d)
    elseif op=='bkopya' or op=='bsifir' then M.blok_bellek_uret(t,d)
    elseif op=='carp_yuksek' then M.carp_yuksek_uret(t,d,false)
    elseif op=='carp_yuksek_s' then M.carp_yuksek_uret(t,d,true)
    elseif op=='bit_say' then
      if H.popcnt then
        local oa=M.dokum_mu(t.a)
        if oa and not M.son_deger(M.yuva_ofset(oa)) then
          b1(0xf3); M.mr(true,0x0fb8,d,TB,nil,1,M.yuva_ofset(oa))
        else
          local ra=M.oku(t.a,1); b1(0xf3); M.rr(true,0x0fb8,d,ra)
        end
      else
        M.swar(d,M.oku(t.a,1),{0x5555555555555555,0x3333333333333333,
                               0x0f0f0f0f0f0f0f0f,0x0101010101010101})
      end
    elseif op=='ilk_bit' then
      if H.bmi1 then
        local oa=M.dokum_mu(t.a)
        if oa and not M.son_deger(M.yuva_ofset(oa)) then
          b1(0xf3); M.mr(true,0x0fbc,d,TB,nil,1,M.yuva_ofset(oa))
        else
          local ra=M.oku(t.a,1); b1(0xf3); M.rr(true,0x0fbc,d,ra)
        end
      else
        local k=H.kazi[2]
        M.rr(true,0x0fbc,k,M.oku(t.a,1)); M.anlik(64,d); M.rr(true,0x0f45,d,k)
      end
    elseif op=='son_bit' then
      local k=H.kazi[2]
      M.rr(true,0x0fbd,k,M.oku(t.a,1)); M.anlik(-1,d); M.rr(true,0x0f45,d,k)
    elseif op=='bayt_ters' then
      M.oku_hedef(t.a,d)
      b1(d>=8 and 0x49 or 0x48); b1(0x0f); b1(0xc8|(d&7))
    elseif op=='bit_ters' then M.bit_ters_uret(d,M.oku(t.a,1))
    elseif op=='ongetir' then
      local rn,ri,olcek,yer=M.adres_kur(t,1,2)
      M.mr(false,0x0f18,1,rn,ri,olcek,yer); return
    elseif op=='bekle' then hex('f3 90'); return
    elseif op=='ftopla' or op=='fcikar' or op=='fcarp' or op=='fbol'
        or op=='fkiyas' or op=='fkarekok' or op=='fters' then M.float_uret(t,d)
    elseif op=='f2f' or op=='i2f' or op=='f2i' then M.donusum_uret(t,d)
    elseif op=='dal' or op=='kosul' or op=='don' or op=='tuzak' then return
    else E.hata('YB/x64: uretilemeyen komut '..op) end
    M.hedef_bitir(t.id,d)
  end

  function M.ymm_tasi(sakla,taban,ofset)
    local Bn=(taban>=8) and 0 or 1
    b1(0xc4); b1(0x80|0x40|(Bn<<5)|0x01); b1(0x7e); b1(sakla and 0x7f or 0x6f)
    local mod=(ofset==0 and (taban&7)~=5) and 0 or ((ofset>=-128 and ofset<=127) and 1 or 2)
    local sib=(taban&7)==4
    b1((mod<<6)|(sib and 4 or (taban&7)))
    if sib then b1(0x24) end
    if mod==1 then b1(ofset&0xff) elseif mod==2 then i32(ofset) end
  end
  function M.blok_bellek_uret(t,d)
    local rd=M.oku(t.a,1)
    local rs=t.b and M.oku(t.b,2) or nil
    local n=t.boy
    if H.ymm_bellek and n>=64 and not t.tasi then

      local o=0
      if t.op=='bsifir' then
        hex('c5 fd ef c0')
        while n-o>=32 do M.ymm_tasi(true,rd,o); o=o+32 end
        hex('c5 f8 77')
        if n-o>=16 then hex('66 0f ef c0'); b1(0xf3); M.mr(false,0x0f7f,0,rd,nil,1,o); o=o+16 end
        if n-o>=8 then local k=H.kazi[3]; M.anlik(0,k); M.mr(true,0x89,k,rd,nil,1,o); o=o+8 end
      else
        while n-o>=32 do M.ymm_tasi(false,rs,o); M.ymm_tasi(true,rd,o); o=o+32 end
        hex('c5 f8 77')
        if n-o>=16 then b1(0xf3); M.mr(false,0x0f6f,0,rs,nil,1,o); b1(0xf3); M.mr(false,0x0f7f,0,rd,nil,1,o); o=o+16 end
        if n-o>=8 then local r=H.kazi[3]; M.mr(true,0x8b,r,rs,nil,1,o); M.mr(true,0x89,r,rd,nil,1,o); o=o+8 end
      end
      if f.kayit[t.id] or f.dokum[t.id] then M.tasi(d,rd) end
      return
    end
    local parca={}
    local o=0
    while n-o>=16 do parca[#parca+1]={o,16}; o=o+16 end
    while n-o>=8 do parca[#parca+1]={o,8}; o=o+8 end
    local function vyukle(vt,rn,off) b1(0xf3); M.mr(false,0x0f6f,vt,rn,nil,1,off) end
    local function vsakla(vt,rn,off) b1(0xf3); M.mr(false,0x0f7f,vt,rn,nil,1,off) end
    if t.op=='bsifir' then
      if n>=16 then hex('66 0f ef c0') end
      local k=H.kazi[3]
      if n%16~=0 then M.anlik(0,k) end
      for _,c in ipairs(parca) do
        if c[2]==16 then vsakla(0,rd,c[1])
        else M.mr(true,0x89,k,rd,nil,1,c[1]) end
      end
    elseif t.tasi then
      local v,x=0,0
      local kayitlar={}
      for i,c in ipairs(parca) do
        if c[2]==16 then vyukle(v,rs,c[1]); kayitlar[i]={'v',v}; v=v+1
        else x=x+1; local r=H.kazi[x==1 and 3 or 2]
          M.mr(true,0x8b,r,rs,nil,1,c[1]); kayitlar[i]={'x',r} end
      end
      for i,c in ipairs(parca) do
        local k=kayitlar[i]
        if k[1]=='v' then vsakla(k[2],rd,c[1])
        else M.mr(true,0x89,k[2],rd,nil,1,c[1]) end
      end
    else
      for _,c in ipairs(parca) do
        if c[2]==16 then vyukle(0,rs,c[1]); vsakla(0,rd,c[1])
        else
          local r=H.kazi[3]
          M.mr(true,0x8b,r,rs,nil,1,c[1]); M.mr(true,0x89,r,rd,nil,1,c[1])
        end
      end
    end
    if f.kayit[t.id] or f.dokum[t.id] then M.tasi(d,rd) end
  end

  function M.hedef_coz(b)
    local n=0
    while b and M.elenen and M.elenen[b] and n<64 do b=f.d[b.k[#b.k]].hedef; n=n+1 end
    return b
  end

  function M.basit_baslik(h)
    local n=#h.k
    local son=n>0 and f.d[h.k[n]]
    if not son or son.op~='kosul' then return false end
    for i=1,n-1 do
      local t=f.d[h.k[i]]
      if t.op~='phi' and not (t.op=='kiyas' and t.kaynasik and son.kaynasik_kiyas==t.id) then return false end
    end
    if son.kaynasik_kiyas then
      local k=f.d[son.kaynasik_kiyas]
      if k.blok~=h then return false end
    end
    return true
  end
  function M.kosul_uret(son,sonraki)
    local dogru,yanlis=M.hedef_coz(son.dogru),M.hedef_coz(son.yanlis)
    if not son.kaynasik_kiyas and not son.tst and not son.tst_bit then
      local sv=M.sabit_mi(son.a)
      if sv~=nil then
        local h=(sv~=0) and dogru or yanlis
        if h~=sonraki then E.jump(h.etiket) end
        return
      end
    end
    local c
    if son.kaynasik_kiyas then c=M.kiyas_uret(f.d[son.kaynasik_kiyas])
    elseif son.tst_bit then
      local ra=M.oku(son.tst_bit[1],1); local rb=M.oku(son.tst_bit[2],2)
      M.rr(true,0x0fa3,rb,ra); c=0x2
    elseif son.tst then M.tst_uret(son.tst); c=X.kosul['!=']
    else
      local oa=M.dokum_mu(son.a)
      local sr=oa and M.son_deger(M.yuva_ofset(oa))
      if oa and not sr then M.grup_imm_mem(true,7,TB,nil,1,M.yuva_ofset(oa),0)
      else local r=sr or M.oku(son.a,1); if not M.bayrak_hazir(r,'!=',false) then M.rr(true,0x85,r,r) end end
      c=X.kosul['!=']
    end
    if sonraki==yanlis then E.kosul_dal64(dogru.etiket,c)
    elseif sonraki==dogru then E.kosul_dal64(yanlis.etiket,X.ters[c])
    else E.kosul_dal64(dogru.etiket,c); E.jump(yanlis.etiket) end
  end
  function M.blok_uret(b,sonraki)
    Y.hiza_iste(f,E,b,H)
    E.mark(b.etiket)
    M.son_yuk=nil; M.bayrak=nil; M.kayitli_yuva={}; M.kazi_ofset={}; M.kazi_konum=E.kod_boy()
    if Y.sayac and E.sayac_global then

      local L=Y.sayac.liste; local idx=#L
      b1(0x48); b1(0xff); b1(0x05)
      E.global_relocations[#E.global_relocations+1]={E.kod_boy(),E.sayac_global,extra=idx*8}; i32(0)
      L[idx+1]={f.ad,b.no,E.kod_boy()}
      M.sayac_kayit=L[idx+1]
    end
    local n=#b.k
    for i=1,n do
      local t=f.d[b.k[i]]
      if not Y.terminal[t.op] then M.komut(t,b) end
    end
    local son=f.d[b.k[n]]
    if not son or not Y.terminal[son.op] then return end
    if son.op=='dal' then
      M.phi_tasi(b,son.hedef)
      local h=M.hedef_coz(son.hedef)
      if h~=sonraki and Y.dongu_dondur and M.duz_sira and M.duz_sira[h] and M.duz_sira[h]<=M.duz_sira[b] and M.basit_baslik(h) then

        M.kosul_uret(f.d[h.k[#h.k]],sonraki)
      elseif h~=sonraki then E.jump(h.etiket) end
    elseif son.op=='kosul' then
      M.kosul_uret(son,sonraki)
    elseif son.op=='don' then
      M.oku_hedef(son.a,0)
      E.jump(f.bitis)
    elseif son.op=='tuzak' then hex('0f 0b') end
  end
  local blok_uret_x64=M.blok_uret
  function M.blok_uret(b,sonraki)
    M.sayac_kayit=nil
    blok_uret_x64(b,sonraki)
    if M.sayac_kayit then M.sayac_kayit[4]=E.kod_boy() end
  end

  function M.uret()
    local kalici=f.kalici_kayitlar

    local cikis,cagri_var=0,false
    for _,b in ipairs(f.duz) do
      for _,id in ipairs(b.k) do
        local t=f.d[id]
        if t.op=='cagri' then
          cagri_var=true
          local c=(H.golge or 0)+math.max(0,#t.args-#H.abi)*8
          if c>cikis then cikis=c end
        end
      end
    end
    cikis=f.rsp_cerceve and (cikis+15)//16*16 or 0
    f.cikis=cikis
    f.yuva_taban=cikis+(#kalici*8+15)//16*16
    local frame=(f.yuva_taban+f.yuva+15)//16*16
    if frame>16773120 then E.hata('YB/x64: cerceve 16 MiB sinirini asti') end
    f.frame=frame

    local toplam=frame
    if f.rsp_cerceve and cagri_var then toplam=frame+8 end
    for _,b in ipairs(f.duz) do b.etiket=E.label() end
    f.bitis=E.label()
    E.mark(f.giris_etiketi)
    local uw_bas=E.kod_boy()
    local uw_alloc,uw_cerceve
    if not f.rsp_cerceve then b1(0x55) end

    local yoklama_siniri=H.windows and 4096 or 65536
    if toplam>yoklama_siniri then
      hex('49 89 e3'); b1(0xb8); u32(toplam)
      local p,son=E.label(),E.label(); E.mark(p)
      hex('48 3d 00 10 00 00'); E.kosul_dal64(son,X.kosul_u['<'])
      hex('49 81 eb 00 10 00 00 41 f6 03 00 48 2d 00 10 00 00'); E.jump(p)
      E.mark(son); hex('49 29 c3 41 f6 03 00')
    end
    if toplam>0 then M.grup_imm(5,4,toplam) end
    uw_alloc=E.kod_boy()-uw_bas
    if not f.rsp_cerceve then hex('48 89 e5') end
    uw_cerceve=E.kod_boy()-uw_bas
    local uw_kayitlar={}
    for i,r in ipairs(kalici) do
      M.mr(true,0x89,r,TB,nil,1,cikis+(i-1)*8)
      uw_kayitlar[#uw_kayitlar+1]={r,cikis+(i-1)*8,E.kod_boy()-uw_bas}
    end
    local uw_prolog=E.kod_boy()-uw_bas
    local cift,ts_yaz={},{}
    for _,b in ipairs(f.duz) do
      for _,id in ipairs(b.k) do
        local t=f.d[id]
        if t.op=='param' then
          local hd=f.kayit[id]
          if t.sira<=#H.abi then
            if hd then cift[#cift+1]={hd,H.abi[t.sira]}
            elseif f.dokum[id] then M.yuva_sakla(H.abi[t.sira],M.yuva_ofset(f.dokum[id])) end
          else
            local o=(f.rsp_cerceve and toplam+8 or frame+16)
                    +(H.golge or 0)+(t.sira-#H.abi-1)*8

            if hd then cift[#cift+1]={hd,nil,nil,o}
            elseif f.dokum[id] then
              local r=H.kazi[1]
              M.mr(true,0x8b,r,TB,nil,1,o)
              M.yuva_sakla(r,M.yuva_ofset(f.dokum[id]))
            end
          end
          if hd and f.tanimda_sakla and f.tanimda_sakla[id] then
            ts_yaz[#ts_yaz+1]={hd,f.tanimda_sakla[id]}
          end
        end
      end
    end
    M.paralel(cift)
    for _,x in ipairs(ts_yaz) do M.yuva_sakla(x[1],M.yuva_ofset(x[2])) end
    M.duz_sira={}
    for i,b in ipairs(f.duz) do M.duz_sira[b]=i end
    M.elenen={}
    if Y.bos_blok_ele then
      for i,b in ipairs(f.duz) do
        local t=#b.k>=1 and f.d[b.k[#b.k]]
        if t and #b.k>1 then
          if not Y.bos_phi_blok_ele then t=nil
          else for j=1,#b.k-1 do if f.d[b.k[j]].op~='phi' then t=nil; break end end end
        end
        if i>1 and t and t.op=='dal' and t.hedef~=b then
          local bos=true
          for _,id in ipairs(t.hedef.k) do
            local p=f.d[id]
            if p.op~='phi' then break end
            local kaynak
            for _,g in ipairs(p.girdi) do if g[1]==b then kaynak=g[2] end end
            if kaynak then
              local rp,rk=f.kayit[id],f.kayit[kaynak]
              local ayni_yuva=(not rp and not rk and f.dokum[id] and f.dokum[kaynak]==f.dokum[id])
              if (not (rp and rk and rp==rk) and not (not rp and not f.dokum[id]) and not ayni_yuva)
                 or (kaynak~=id and f.tanimda_sakla and f.tanimda_sakla[id]) then bos=false end
            end
          end
          if bos then M.elenen[b]=true end
        end
      end
      for b in pairs(M.elenen) do
        local x,n=b,0
        while x and M.elenen[x] and n<64 do x=f.d[x.k[#x.k]].hedef; n=n+1 end
        if n>=64 then M.elenen[b]=nil end
      end
    end
    for i,b in ipairs(f.duz) do
      if not M.elenen[b] then
        local j=i+1
        while f.duz[j] and M.elenen[f.duz[j]] do j=j+1 end
        M.blok_uret(b,M.hedef_coz(f.duz[j]) and f.duz[j] or nil)
      end
    end
    E.mark(f.bitis)
    for i,r in ipairs(kalici) do M.mr(true,0x8b,r,TB,nil,1,cikis+(i-1)*8) end
    if f.rsp_cerceve then
      if toplam>0 then M.grup_imm(0,4,toplam) end
      b1(0xc3)
    else
      M.mr(true,0x8d,4,5,nil,1,frame)
      b1(0x5d); b1(0xc3)
    end
    if H.windows and E.unwind then
      E.unwind[#E.unwind+1]={uw_bas,E.kod_boy(),toplam,uw_kayitlar,uw_prolog,
                             uw_alloc,uw_cerceve,rsp=f.rsp_cerceve}
    end
  end

  return M
end

function Y.x64_hedef(windows)
  local H={}
  if windows then
    H.ucucu={0,2,8,9}
    H.kalici={3,6,7,12,13,14,15}
    H.abi={1,2,8,9}
    H.golge=32
  else
    H.ucucu={0,2,6,7,8,9}
    H.kalici={3,12,13,14,15}
    H.abi={7,6,2,1,8,9}
    H.golge=0
  end
  H.kazi={11,10,1}
  H.kalici_kume={}
  for _,r in ipairs(H.kalici) do H.kalici_kume[r]=true end

  H.bozan_kume={bol={0,2},kalan={0,2},carp_yuksek={0,2},carp_yuksek_s={0,2},
                atomik={0}}
  H.bozan_kullanim={atomik=1}
  H.windows=windows
  H.blok_bellek=true
  H.sec_kaynastirma_yok=os.getenv('YB_X64_SELECT')=='0'
  H.yuk_katlama=true
  H.x64=true
  H.genel_katlama=os.getenv('YB_GENEL')~='0'
  H.remat_adres=os.getenv('YB_REMAT')~='0'
  H.cagri_kaydet=os.getenv('YB_X64_CAGRI_KAYDET')~='0'
  H.cagri_kaydet_carpan=tonumber(os.getenv('YB_X64_CAGRI_CARPAN') or '4')
  H.cagri_kaydet_max=tonumber(os.getenv('YB_X64_CAGRI_MAX') or '2')

  if Y.x64_ic_hizli and os.getenv('YB_X64_YMM')~='0' then
    H.ymm_bellek=true
    H.blok_bellek_genis=tonumber(os.getenv('YB_BLOK_GENIS') or '1024')
  end

  if Y.x64_ic_hizli then

    local az={0,1,2,8,9,10}
    local az11={0,1,2,8,9,10,11}
    H.ic_bozan={['vektör_topla_i32']=az,['vektör_topla_i16']=az,['vektör_çıkar_i16']=az,
                ['vektör_enbüyük_i16']=az,['vektör_topla_i16_i32']=az,
                ['vektör_topla_i8_i16']=az,['vektör_çıkar_i8_i16']=az,
                ['nokta_u8_i8_i32']={0,1,2,8,10,11},
                ['kırp_çift_i32_u8']=az11,['çarp_kırp_i16_u8']=az11}
  end
  H.popcnt=Y.x64_popcnt
  H.bmi1=Y.x64_bmi1
  H.bmi2=Y.x64_bmi2
  return H
end

local function ara_yeni() return {p={},u={}} end

local function ekle_aralik(it,a,b)
  if b<a then b=a end
  local p=it.p
  if #p==0 then p[1]=a; p[2]=b; return end
  if b<p[1]-1 then table.insert(p,1,b); table.insert(p,1,a); return end
  if a<p[1] then p[1]=a end
  if b>p[2] then p[2]=b end
end

local function aralik_bas(it) return it.p[1] end
local function aralik_son(it) return it.p[#it.p] end

local function kapsar(it,pos)
  local p=it.p
  for i=1,#p,2 do
    if pos<p[i] then return false end
    if pos<=p[i+1] then return true end
  end
  return false
end

local function ilk_kesisme(a,b)
  local pa,pb=a.p,b.p
  if #pa==0 or #pb==0 or pa[#pa]<pb[1] or pb[#pb]<pa[1] then return nil end

  local function ilk(p,v,bas)
    local lo,hi=(bas+1)//2,#p//2
    while lo<hi do
      local m=(lo+hi)//2
      if p[2*m]<v then lo=m+1 else hi=m end
    end
    return 2*lo-1
  end
  local i,j=1,1
  if #pa>8 and pa[2]<pb[1] then i=ilk(pa,pb[1],i) end
  if #pb>8 and pb[2]<pa[1] then j=ilk(pb,pa[1],j) end
  while i<=#pa and j<=#pb do
    local a1,a2=pa[i],pa[i+1]
    local b1,b2=pb[j],pb[j+1]
    local lo=a1>b1 and a1 or b1
    local hi=a2<b2 and a2 or b2
    if lo<=hi then return lo end
    if a2<b2 then
      i=i+2
      if i<=#pa and #pa-i>8 and pa[i+1]<b1 then
        if pa[#pa]<b1 then return nil end
        i=ilk(pa,b1,i)
      end
    else
      j=j+2
      if j<=#pb and #pb-j>8 and pb[j+1]<a1 then
        if pb[#pb]<a1 then return nil end
        j=ilk(pb,a1,j)
      end
    end
  end
  return nil
end

local function sonraki_kullanim(it,pos)
  for _,q in ipairs(it.u) do if q>=pos then return q end end
  return math.maxinteger
end

Y.ara_yeni=ara_yeni; Y.ekle_aralik=ekle_aralik; Y.kapsar=kapsar
Y.ilk_kesisme=ilk_kesisme; Y.sonraki_kullanim=sonraki_kullanim
Y.aralik_bas=aralik_bas; Y.aralik_son=aralik_son

function Y.konumla(f)
  local p=0
  for _,b in ipairs(f.duz) do
    b.bas=p
    for _,id in ipairs(b.k) do p=p+4; f.d[id].konum=p end
    p=p+4
    b.bit=p

    p=p+4
  end
  f.son_konum=p+4
end

function Y.canlilik(f)
  local giris,cikis={},{}
  for _,b in ipairs(f.duz) do giris[b.no]={}; cikis[b.no]={} end
  local degisti=true
  local tur=0
  while degisti and tur<500 do
    degisti=false; tur=tur+1
    for i=#f.duz,1,-1 do
      local b=f.duz[i]
      local c={}
      for _,s in ipairs(b.ardil) do
        for v in pairs(giris[s.no]) do c[v]=true end
        for _,id in ipairs(s.k) do
          local t=f.d[id]
          if t.op~='phi' then break end
          for _,g in ipairs(t.girdi) do if g[1]==b then c[g[2]]=true end end
        end
      end
      local g={}
      for v in pairs(c) do g[v]=true end
      for j=#b.k,1,-1 do
        local id=b.k[j]; local t=f.d[id]
        g[id]=nil
        if t.op~='phi' then
          local function s(x) if x then g[x]=true end end
          s(t.a); s(t.b); s(t.c)
          if t.args then for _,x in ipairs(t.args) do g[x]=true end end
          if t.dolayli then g[t.dolayli]=true end
        end
      end
      local ec,eg=cikis[b.no],giris[b.no]
      local fark=false
      for v in pairs(c) do if not ec[v] then fark=true end end
      for v in pairs(g) do if not eg[v] then fark=true end end
      if fark then degisti=true end
      cikis[b.no]=c; giris[b.no]=g
    end
  end
  f.canli_giris=giris; f.canli_cikis=cikis
end

function Y.araliklar(f,H)
  local ara={}
  local sabit={}
  local function al(id)
    local it=ara[id]
    if not it then it=ara_yeni(); ara[id]=it end
    return it
  end
  local function sabit_al(r)
    local it=sabit[r]
    if not it then it=ara_yeni(); sabit[r]=it end
    return it
  end
  local sabit2={}; local cagrilar={}
  local function sabit2_al(r)
    local it=sabit2[r]
    if not it then it=ara_yeni(); sabit2[r]=it end
    return it
  end
  for i=#f.duz,1,-1 do
    local b=f.duz[i]

    for v in pairs(f.canli_cikis[b.no]) do ekle_aralik(al(v),b.bas,b.bit) end
    for j=#b.k,1,-1 do
      local id=b.k[j]
      local t=f.d[id]
      local pos=t.konum
      if not Y.sonucsuz[t.op] then
        local it=al(id)
        if #it.p==0 then ekle_aralik(it,pos+2,pos+2) else it.p[1]=pos+2 end
      end

      local bozan=H.bozan_kume and H.bozan_kume[t.op]
      local cagri_mi=t.op=='cagri' or t.op=='ic'
      if t.op=='ic' and H.ic_bozan and H.ic_bozan[t.ad] then
        bozan=H.ic_bozan[t.ad]; cagri_mi=false
      elseif cagri_mi then bozan=H.ucucu; cagrilar[#cagrilar+1]=pos end
      if bozan then

        local bas=(H.bozan_kullanim and H.bozan_kullanim[t.op]) and pos or pos+1
        for _,r in ipairs(bozan) do
          ekle_aralik(sabit_al(r),bas,pos+1)
          if not cagri_mi then ekle_aralik(sabit2_al(r),bas,pos+1) end
        end
      end
      if t.op~='phi' then
        local function kullan(x)
          if not x then return end
          local it=al(x); ekle_aralik(it,b.bas,pos); it.u[#it.u+1]=pos
        end
        kullan(t.a); kullan(t.b); kullan(t.c)
        if t.kaynasik_yuk then
          local y=f.d[t.kaynasik_yuk]
          kullan(y.a); kullan(y.c)
        end
        if t.kaynasik_kiyas then
          local k=f.d[t.kaynasik_kiyas]
          if k and k.kaynasik_yuk then
            local y=f.d[k.kaynasik_yuk]
            kullan(y.a); kullan(y.c)
          end
          if k and k.kaynasik_ek then
            for _,e in ipairs(k.kaynasik_ek) do
              local ye=f.d[e]; kullan(ye.a); kullan(ye.b); kullan(ye.c)
              if ye.kaynasik_yuk then local ly=f.d[ye.kaynasik_yuk]; kullan(ly.a); kullan(ly.c) end
            end
          end
        end
        if t.kaynasik_ek then
          for _,e in ipairs(t.kaynasik_ek) do
            local y=f.d[e]; kullan(y.a); kullan(y.b); kullan(y.c)
            if y.kaynasik_yuk then local ly=f.d[y.kaynasik_yuk]; kullan(ly.a); kullan(ly.c) end
          end
        end
        if t.args then for _,x in ipairs(t.args) do kullan(x) end end
        if t.dolayli then kullan(t.dolayli) end
      end
    end

    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op~='phi' then break end
      local it=al(id)
      if #it.p>0 then it.p[1]=t.konum+2 end
    end

    for _,s in ipairs(b.ardil) do
      for _,id in ipairs(s.k) do
        local t=f.d[id]
        if t.op~='phi' then break end
        for _,g in ipairs(t.girdi) do
          if g[1]==b then

            local tg=f.d[g[2]]
            local bas=(tg and tg.blok==b and tg.op~='phi' and tg.konum) and tg.konum+2 or b.bas
            local it=al(g[2]); ekle_aralik(it,bas,b.bit); it.u[#it.u+1]=b.bit
          end
        end
      end
    end
  end
  for _,it in pairs(ara) do table.sort(it.u) end
  table.sort(cagrilar)
  f.ara=ara; f.sabit_ara=sabit; f.sabit_ara_cagrisiz=sabit2; f.cagri_konumlari=cagrilar
end

Y.bellek_siniri={['bellek_kopyala']=256,['bellek_taşı']=64,['__t_memset']=256}

function Y.bellek_indir(f,H)
  if not H.blok_bellek then return false end
  local degisti=false
  local function sb(id) local t=f.d[id]; if t and t.op=='sabit' then return t.s end end
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op=='cagri' and t.dis and Y.bellek_siniri[t.dis] and t.args then
        local n=sb(t.args[3])
        local sinir=Y.bellek_siniri[t.dis]
        if H.blok_bellek_genis and t.dis~='bellek_taşı' then sinir=H.blok_bellek_genis end
        if n and n>0 and n<=sinir and n%8==0 then
          if t.dis=='__t_memset' then
            if sb(t.args[2])==0 then
              t.op='bsifir'; t.a=t.args[1]; t.boy=n
              t.args=nil; t.dis=nil; t.abi=nil; degisti=true
            end
          else
            t.op='bkopya'; t.a=t.args[1]; t.b=t.args[2]; t.boy=n
            t.tasi=(t.dis=='bellek_taşı'); t.args=nil; t.dis=nil; t.abi=nil
            degisti=true
          end
        end
      end
    end
  end
  return degisti
end

Y.takma_ad_ok=os.getenv('YB_TAKMA')~='0'

Y.bellek_terfi_ok=os.getenv('YB_TERFI')~='0'
function Y.bellek_terfi(f)
  if not Y.bellek_terfi_ok or not Y.takma_ad_ok then return false end
  Y.kok_analiz(f)
  local degisti=false
  for _,d in ipairs(Y.dongular(f)) do
    local on=Y.on_blok(f,d)
    if on and on.son then
      local bellek={}; local engel=false
      for _,b in ipairs(d.sira) do for _,id in ipairs(b.k) do
        local t=f.d[id]
        if t.op=='yukle' or t.op=='sakla' then bellek[#bellek+1]=t
        elseif t.op=='cagri' or t.op=='ic' or t.op=='atomik' or t.op=='bkopya' or t.op=='bsifir' then engel=true end
      end end
      if not engel then
        local gruplar,sira={},{}
        for _,t in ipairs(bellek) do
          local taban=Y.coz(f,t.a)
          local tb=f.d[taban]
          if t.bit==64 and not t.c and t.bolge and tb and not d.govde[tb.blok] then
            local key=taban..'|'..(t.ofset or 0)
            if not gruplar[key] then gruplar[key]={yukler={},saklar={},uye={}}; sira[#sira+1]=key end
            local g=gruplar[key]
            if t.op=='yukle' then g.yukler[#g.yukler+1]=t else g.saklar[#g.saklar+1]=t end
            g.uye[t.id]=true
          end
        end
        for _,key in ipairs(sira) do
          local g=gruplar[key]
          if #g.saklar>0 and #g.yukler>0 then
            local temsil=g.saklar[1]
            local ok=true
            for _,o in ipairs(bellek) do
              if not g.uye[o.id] and not Y.ayrik(f,o,temsil) then ok=false; break end
            end
            if ok then

              local y0=g.yukler[1]
              f.n=f.n+1
              local v0={op='yukle',a=Y.coz(f,y0.a),ofset=y0.ofset,bit=64,isaretli=false,sinif=y0.sinif,
                        bolge=y0.bolge,olcek=y0.olcek,id=f.n,blok=on,tur='i'}
              f.d[f.n]=v0
              table.insert(on.k,#on.k,f.n)
              local giris,cikis={},{}
              local bas=d.bas

              local philer={}
              for _,b in ipairs(d.sira) do
                if b==bas or #b.oncul>1 then
                  local p2=Y.ek_bas(f,b,{op='phi',girdi={}})
                  giris[b]=p2; philer[#philer+1]={b,p2}
                end
              end
              for _,b in ipairs(d.sira) do
                local cur=giris[b]
                if not cur then cur=cikis[b.oncul[1]] end
                for _,id in ipairs(b.k) do
                  local t=f.d[id]
                  if g.uye[id] then
                    if t.op=='yukle' then
                      t.op='kopya'; t.a=cur; t.b=nil; t.c=nil; t.ofset=nil; t.bolge=nil
                    else cur=t.b end
                  end
                end
                cikis[b]=cur
              end
              if os.getenv('YB_TERFI_IZ') then io.stderr:write('TERFI '..f.ad..' '..key..'\n') end
              for _,x in ipairs(philer) do
                local b,p2=x[1],x[2]
                for _,o in ipairs(b.oncul) do
                  local v=d.govde[o] and cikis[o] or v0.id
                  f.d[p2].girdi[#f.d[p2].girdi+1]={o,v}
                end
              end
              degisti=true
            end
          end
        end
      end
    end
  end
  return degisti
end
function Y.kok_analiz(f)
  local kok,kacan={},{}
  local function izle(id,derin)
    if not id or derin>12 then return nil end
    local k=kok[id]
    if k~=nil then return k~=false and k or nil end
    kok[id]=false
    local t=f.d[id]
    if not t then return nil end
    local r
    if t.op=='yuva_adres' then r={tur='yuva',ofset=t.ofset}
    elseif t.op=='genel_adres' and t.g then r={tur='genel',g=t.g,readonly=t.g.readonly and true or false}
    elseif t.op=='kopya' then r=izle(t.a,derin+1)
    elseif t.op=='topla' then
      local ka,kb=izle(t.a,derin+1),izle(t.b,derin+1)
      if ka and kb then
        if ka.tur=='yuva' then kacan[ka.ofset]=true end
        if kb.tur=='yuva' then kacan[kb.ofset]=true end
      else r=ka or kb end
    elseif t.op=='cikar' then
      local ka,kb=izle(t.a,derin+1),izle(t.b,derin+1)
      if kb and kb.tur=='yuva' then kacan[kb.ofset]=true end
      if not kb then r=ka end
    end
    kok[id]=r or false
    return r
  end
  local function kacir(id)
    local k=id and izle(id,0)
    if k and k.tur=='yuva' then kacan[k.ofset]=true end
  end
  for _,b in ipairs(f.bloklar) do
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      local op=t.op
      izle(id,0)
      if op=='yukle' or op=='ongetir' then
        if t.c then kacir(t.c) end
      elseif op=='sakla' then
        kacir(t.b); if t.c then kacir(t.c) end
      elseif op=='bkopya' or op=='bsifir' then

      elseif op=='topla' or op=='kopya' or op=='yuva_adres' or op=='genel_adres' or op=='sabit' then
      elseif op=='cikar' then
        kacir(t.b)
      elseif op=='phi' then
        for _,g in ipairs(t.girdi) do kacir(g[2]) end
      else
        kacir(t.a); kacir(t.b); kacir(t.c); kacir(t.dolayli)
        if t.args then for _,x in ipairs(t.args) do kacir(x) end end
      end
    end
  end
  f.kok=kok; f.kacan_yuva=kacan
end

function Y.erisim_koku(f,t)
  if not f.kok or not t or not t.a then return nil end
  local k=f.kok[Y.coz(f,t.a)]
  if k and k~=false then return k end
end

function Y.ayrik(f,x,y)
  if not Y.takma_ad_ok then return false end
  local kx,ky=Y.erisim_koku(f,x),Y.erisim_koku(f,y)
  if (kx and kx.readonly) or (ky and ky.readonly) then return true end
  local p,q=x.bolge,y.bolge
  if p and q and Y.coz(f,p.kok)==Y.coz(f,q.kok) then
    if p.ofs+p.boy<=q.ofs or q.ofs+q.boy<=p.ofs then return true end
  end
  if kx and ky then
    if kx.tur~=ky.tur then return true end
    if kx.tur=='genel' and kx.g~=ky.g then return true end
    if kx.tur=='yuva' and kx.ofset~=ky.ofset then return true end
  elseif kx and kx.tur=='yuva' and not (f.kacan_yuva and f.kacan_yuva[kx.ofset]) then
    return true
  elseif ky and ky.tur=='yuva' and not (f.kacan_yuva and f.kacan_yuva[ky.ofset]) then
    return true
  end
  return false
end

local function yuk_deger_uygun(f,vid,bit,isaretli)
  if bit==64 then return true end
  local v=f.d[vid]
  if not v then return false end
  if v.op=='sabit' then
    if isaretli then local lim=1<<(bit-1); return v.s>=-lim and v.s<lim
    else return v.s>=0 and v.s<(1<<bit) end
  end
  if (v.op=='yukle' or v.op=='genislet') and v.bit==bit and v.isaretli==isaretli then return true end
  if (v.op=='yukle' or v.op=='genislet') and v.bit<bit and not v.isaretli then return true end
  local bs=Y.bit_siniri(f,vid,0)
  if bs and ((not isaretli and bs<=bit) or (isaretli and bs<bit)) then return true end
  return false
end

function Y.yuk_ele(f)
  local degisti=false
  Y.kok_analiz(f)
  local function anahtar(t,bit,isaretli)
    return table.concat({tostring(Y.coz(f,t.a)),tostring(t.c and Y.coz(f,t.c) or nil),
                         tostring(t.ofset or 0),tostring(bit),tostring(isaretli),
                         tostring(t.olcek or 1)},'|')
  end
  local function kopya_tablo(m)
    local r={}
    for k,v in pairs(m) do r[k]=v end
    return r
  end

  local blok_bozan,blok_saklar={},{}
  for _,b in ipairs(f.duz) do
    local bs={}
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op=='sakla' then bs[#bs+1]=t
      elseif t.op=='cagri' or t.op=='ic' or t.op=='atomik'
          or t.op=='bkopya' or t.op=='bsifir' then blok_bozan[b]=true; break end
    end
    blok_saklar[b]=bs
  end
  local function gez(b,giris)
    local gorulen=kopya_tablo(giris)
    for _,id in ipairs(b.k) do
      local t=f.d[id]
      if t.op=='yukle' then
        local a=anahtar(t,t.bit,t.isaretli)
        local onceki=gorulen[a]
        if onceki and onceki.val and f.d[onceki.val] and f.d[onceki.val].op~='kopya' then
          t.op='kopya'; t.a=onceki.val; t.b=nil; t.c=nil; degisti=true
        else
          gorulen[a]={val=id,erisim=t}
        end
      elseif t.op=='sakla' then
        local y={}
        for k,v in pairs(gorulen) do
          if Y.ayrik(f,t,v.erisim) then y[k]=v end
        end
        gorulen=y

        local vid=Y.coz(f,t.b)
        if vid and f.d[vid] and f.d[vid].op~='kopya' then
          if yuk_deger_uygun(f,vid,t.bit,false) then
            gorulen[anahtar(t,t.bit,false)]={val=vid,erisim=t}
          end
          if yuk_deger_uygun(f,vid,t.bit,true) then
            gorulen[anahtar(t,t.bit,true)]={val=vid,erisim=t}
          end
        end
      elseif t.op=='atomik' or t.op=='bkopya' or t.op=='bsifir' then
        local y={}
        for k,v in pairs(gorulen) do
          local rk=Y.erisim_koku(f,v.erisim)
          if rk and rk.readonly then y[k]=v end
        end
        gorulen=y
      elseif t.op=='cagri' or t.op=='ic' then

        gorulen={}
      end
    end
    for _,c in ipairs(f.dom_cocuk[b.no]) do
      local cg={}
      if #c.oncul==1 and c.oncul[1]==b then
        cg=gorulen
      elseif #c.oncul>=2 then
        local guvenli=true
        for _,o in ipairs(c.oncul) do
          if o~=b then
            if Y.baskin_mi(f,c,o) or blok_bozan[o] or #o.oncul~=1 or o.oncul[1]~=b then
              guvenli=false; break
            end
          end
        end
        if guvenli then
          cg=kopya_tablo(gorulen)
          for _,o in ipairs(c.oncul) do
            if o~=b then
              for _,st in ipairs(blok_saklar[o] or {}) do
                local y={}
                for k,v in pairs(cg) do if Y.ayrik(f,st,v.erisim) then y[k]=v end end
                cg=y
              end
            end
          end
        end
      end
      gez(c,cg)
    end
  end
  gez(f.duz[1],{})
  return degisti
end

local function bos_blok(f,b)
  local n=#b.k
  local t=n>0 and f.d[b.k[n]]
  if not t or t.op~='dal' then return false end
  if n==1 then return t.hedef end

  if n-1>Y.kosul_kol_siniri then return false end
  for i=1,n-1 do
    local x=f.d[b.k[i]]
    if not Y.saf[x.op] or x.op=='phi' or x.op=='sabit' then return false end
  end
  return t.hedef
end
Y.kosul_kol_siniri=tonumber(os.getenv('YB_KOSUL_KOL') or '0')

function Y.kosul_donustur(f)
  local degisti=false
  local liste={}
  for _,b in ipairs(f.duz) do liste[#liste+1]=b end
  for _,b in ipairs(liste) do
    local son=b.son and f.d[b.son]
    if son and son.op=='kosul' and b.sira then
      local T,F=son.dogru,son.yanlis
      local jt=T and bos_blok(f,T)
      local jf=F and bos_blok(f,F)
      local J,vt_blok,vf_blok
      if jt and jf and jt==jf and #T.oncul==1 and #F.oncul==1 then
        J=jt; vt_blok=T; vf_blok=F
      elseif jt==F and #T.oncul==1 then
        J=F; vt_blok=T; vf_blok=b
      elseif jf==T and #F.oncul==1 then
        J=T; vt_blok=b; vf_blok=F
      end
      if J and J~=b then

        local sayi=0
        for _,o in ipairs(J.oncul) do
          if o==vt_blok or o==vf_blok then sayi=sayi+1 end
        end
        if sayi==#J.oncul then
          local c=son.a
          local yeni_phi={}
          local uygun=true
          for _,id in ipairs(J.k) do
            local t=f.d[id]
            if t.op~='phi' then break end
            local a,bv
            for _,g in ipairs(t.girdi) do
              if g[1]==vt_blok then a=g[2] elseif g[1]==vf_blok then bv=g[2] end
            end
            if not a or not bv then uygun=false end
            yeni_phi[#yeni_phi+1]={id,a,bv}
          end
          if uygun then
            for _,x in ipairs(yeni_phi) do
              local t=f.d[x[1]]
              if x[2]==x[3] then t.op='kopya'; t.a=x[2]; t.girdi=nil
              else t.op='sec'; t.a=c; t.b=x[2]; t.c=x[3]; t.girdi=nil end
            end

            for _,kol in ipairs({vt_blok,vf_blok}) do
              if kol~=b then
                for i=1,#kol.k-1 do
                  local id=kol.k[i]
                  f.d[id].blok=b
                  table.insert(b.k,#b.k,id)
                end
                kol.k={kol.k[#kol.k]}
              end
            end

            son.op='dal'; son.hedef=J; son.a=nil; son.dogru=nil; son.yanlis=nil
            b.ardil={J}
            local yo={}
            for _,o in ipairs(J.oncul) do
              if o~=vt_blok and o~=vf_blok then yo[#yo+1]=o end
            end
            yo[#yo+1]=b; J.oncul=yo
            if vt_blok~=b then vt_blok.sira=nil end
            if vf_blok~=b then vf_blok.sira=nil end
            degisti=true
          end
        end
      end
    end
  end
  if degisti then
    local y={}
    for _,b in ipairs(f.bloklar) do if b.sira then y[#y+1]=b end end
    f.bloklar=y
  end
  return degisti
end

local function main()

local path=arg[1];local location=1;local locations={}
local function fail(s)
  local at=locations[location] or {path or 'T',location}
  error(s:match(':%d+: ') and s or (at[1]..':'..at[2]..': '..s),0)
end
if path=='--help' or path=='-h' then
  print('T 0.8: lua t.lua kaynak.t --arch macos|windows|linux|android --cpu arm64|x86_64 --instruction auto|scalar|neon|sse2|avx|avx2|avx512|avx512bw --arka yeni|eski --avx512 evet|hayır --avx-vnni evet|hayır --opt 0|2 --gom dosya --pgo girdi --output dosya')
  return
end
local optimization=2;local symbol_map;local arka='yeni';local dokum;local yb_inline=28
Y.gom={}
local target,platform,instruction,output='arm64','macos',nil,nil
local modern=arg[2] and arg[2]:sub(1,1)=='-'
local emit=modern and 'exe' or 'obj';local explicit_cpu=false
if modern then
  local i=2
  while i<=#arg do
    local flag,value=arg[i],arg[i+1]
    if not value then fail('seçenek değeri eksik: '..flag) end
    if flag=='--opt' then optimization=tonumber(value);if optimization~=0 and optimization~=2 then fail('--opt 0 veya 2 olmalı') end
    elseif flag=='--arch' then platform=value
    elseif flag=='--cpu' then target=value;explicit_cpu=true
    elseif flag=='--emit' then emit=value
    elseif flag=='--instruction' then instruction=value
    elseif flag=='--output' or flag=='-o' then output=value
    elseif flag=='--harita' then symbol_map=value
    elseif flag=='--sayac' then Y.sayac={dosya=value,liste={}}
    elseif flag=='--pgo' then Y.pgo=value
    elseif flag=='--profil' then
      Y.profil={}
      for satir in io.lines(value) do
        local k,fn,x,y=satir:match('^(%a)%s+(%S+)%s+(%S+)%s*(%S*)')
        if k=='F' then Y.profil[fn]={imza=x,b={}}
        elseif k=='B' and Y.profil[fn] then Y.profil[fn].b[tonumber(x)]=tonumber(y)
        elseif k=='I' then Y.profil_sicak=Y.profil_sicak or {}; Y.profil_sicak[fn]=true end
      end
    elseif flag=='--arka' then arka=value
    elseif flag=='--avx-vnni' then
      if value~='evet' and value~='hayır' and value~='1' and value~='0' then fail('--avx-vnni evet|hayır|1|0 olmalı') end
      Y.avx_vnni=(value=='evet' or value=='1')
    elseif flag=='--avx512' then Y.avx512_auto=(value=='evet' or value=='1')
    elseif flag=='--dokum' then dokum=value
    elseif flag=='--inline' then yb_inline=tonumber(value)
    elseif flag=='--gom' then
      local n,f=value:match('^([^=]+)=(.+)$')
      if n then Y.gom[n]=f else Y.gom_dosya=value end
    else fail('bilinmeyen seçenek: '..flag) end
    i=i+2
  end
  if platform=='windows' then
    if explicit_cpu and target~='x86_64' then fail('Windows hedefi şu an yalnızca x86_64') end
    target='x86_64'
  end
else
  if #arg>3 then fail('fazla konumsal argüman') end
  target=arg[2] or target;output=arg[3]
end
if platform~='macos' and platform~='windows' and platform~='linux' and platform~='android' then fail('--arch macos, windows, linux veya android olmalı') end
if target~='arm64' and target~='x86_64' then fail('--cpu arm64 veya x86_64 olmalı') end
local windows=platform=='windows'
local linux=platform=='linux' or platform=='android'
if emit~='obj' and emit~='exe' then fail('--emit obj veya exe olmalı') end
if windows and not modern then emit='exe' end
if (windows or linux) and emit~='exe' then fail('Windows/Linux çıktısı doğrudan çalıştırılabilir; --emit exe kullanın') end
instruction=instruction or (target=='arm64' and 'neon' or 'auto')
if target=='arm64' and instruction=='auto' then instruction='neon' end
if target=='x86_64' and os.getenv('YB_SOGUK_SONA')~='0' then Y.soguk_sona_ok=true end
if instruction=='sse' then instruction='sse2' end
if instruction=='avx-512' then instruction='avx512' end
if instruction=='avx-512bw' then instruction='avx512bw' end
if Y.pgo and not Y.sayac then

  local function q(x) return "'"..x:gsub("'","'\\''").."'" end
  local hs,hc=io.popen('uname -sm'):read('l'):match('(%S+)%s+(%S+)')
  hs=hs=='Darwin' and 'macos' or 'linux';hc=(hc=='x86_64' or hc=='amd64') and 'x86_64' or 'arm64'
  local ortam=''
  if target~=hc then
    if hs=='macos' and target=='x86_64' then ortam='ROSETTA_ADVERTISE_AVX=1 ' else fail('--pgo: '..target..' bu makinede koşturulamıyor') end
  end
  local komut=q(arg[-1])..' '..q(arg[0])..' '..q(path)
  local atla={['--arch']=1,['--cpu']=1,['--instruction']=1,['--output']=1,['-o']=1,['--pgo']=1,['--profil']=1,['--harita']=1,['--dokum']=1}
  for i=2,#arg,2 do if not atla[arg[i]] then komut=komut..' '..arg[i]..' '..q(arg[i+1]) end end
  local ins=instruction:sub(1,6)=='avx512' and 'avx2' or instruction
  local pgo_env=(ins~=instruction) and ('YB_PGO_INS='..instruction..' ') or ''
  local d=os.tmpname();os.remove(d);os.execute('mkdir -p '..q(d))
  local m=d..'/m'
  komut=pgo_env..komut..' --arch '..hs..' --cpu '..target..' --instruction '..ins..' --sayac '..q(m..'.s')..' --output '..q(m)
  local function tur(ek)
    os.remove(d..'/t_sayac.bin')
    if not os.execute(komut..ek..' >/dev/null') then fail('--pgo: sayaçlı derleme başarısız') end
    if not os.execute('(cd '..q(d)..' && '..ortam..q(m)..' >/dev/null) <'..q(Y.pgo)) then fail('--pgo: sayaçlı koşu başarısız') end
    local c=assert(io.open(d..'/t_sayac.bin','rb')):read('a')
    local imza,p,giris,bas={},{},{},{}
    for l in io.lines(m..'.s.imza') do local fn,x=l:match('(%S+) (%S+)');imza[fn]=x end
    for l in io.lines(m..'.s') do
      local i,fn,b,a=l:match('(%d+) (%S+) (%d+) (%x+)');i,a=tonumber(i),tonumber(a,16)
      local n=string.unpack('<i8',c,8*i+1)
      if imza[fn] then p[fn]=p[fn] or {imza=imza[fn],b={}};p[fn].b[tonumber(b)]=n end
      if not bas[fn] or a<bas[fn] then bas[fn]=a;giris[fn]=n end
    end
    return p,giris
  end
  local giris;Y.profil,giris=tur('')
  if os.getenv('YB_PGO_INL')~='0' then
    local ust=0;for _,n in pairs(giris) do ust=math.max(ust,n) end
    if ust>0 then
      local f=assert(io.open(d..'/sicak','w'))
      for fn,n in pairs(giris) do if n>=0.1*ust then Y.profil_sicak=Y.profil_sicak or {};Y.profil_sicak[fn]=true;f:write('I '..fn..' 1\n') end end
      f:close()
      if Y.profil_sicak then Y.profil=tur(' --profil '..q(d..'/sicak')) end
    end
  end
  os.execute('rm -rf '..q(d))
end

Y.x64_ic_hizli=target=='x86_64' and os.getenv('YB_IC_HIZLI')~='0' and (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw')

Y.x64_dilim={['seyrek_karma_indis_u8_i8_i32']=1,['seyrek_çift_indis_u8_i16_i32']=1,['yoğun_çift_u8_i16_i32']=1,['satır_topla_çıkar_i16']=1,['satır_topla_çıkar_i8_i16']=1,['satır_topla_çıkar_karma']=1,
  ['satır_çarp_kırp_indis4_i8_i16_u8']=(instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw') and 1 or nil,['indis4_u8']=1,['çarp_kırp_indis4_i16_u8']=1,['seyrek_blok_indis_u8_i8_i32']=1,['seyrek_blok_u8_i8_i32']=1,['çarp_kırp_i16_u8']=1,['kırp_çift_i32_u8']=1,
  ['nokta_u8_i8_i32']=1,['yoğun_blok_u8_i8_i32']=1}

Y.simd_stub=os.getenv('YB_SIMD_STUB')~='0'
Y.x64_stub_dilim={['satır_topla_çıkar_karma']=1,['satır_topla_çıkar_i16']=1,['satır_topla_çıkar_i8_i16']=1,
  ['satır_çarp_kırp_indis4_i8_i16_u8']=1,['çarp_kırp_indis4_i16_u8']=1,['seyrek_blok_indis_u8_i8_i32']=1,
  ['seyrek_karma_indis_u8_i8_i32']=1}
Y.x64_popcnt=target=='x86_64' and os.getenv('YB_POPCNT')~='0' and
             (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw')

Y.x64_bmi1=target=='x86_64' and os.getenv('YB_BMI1')~='0' and
           (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw')

Y.x64_bmi2=target=='x86_64' and os.getenv('YB_BMI2')~='0' and
           (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw')

if Y.avx_vnni and (target~='x86_64' or (instruction~='auto' and instruction~='avx2')) then
  fail('--avx-vnni yalnız x86_64 auto|avx2 ile kullanılabilir')
end
local levels={auto=1,scalar=0,sse2=1,avx=2,avx2=3,avx512=4,avx512bw=4,neon=1}
if not levels[instruction] then fail('bilinmeyen komut kümesi: '..instruction) end
if (target=='arm64' and instruction~='neon' and instruction~='scalar') or
   (target=='x86_64' and instruction=='neon') then fail('CPU ve komut kümesi uyuşmuyor') end
output=output or (windows and 'program.exe' or (emit=='exe' and 'program' or 'program.o'))
if not path then fail('kullanım: lua t.lua kaynak.t --arch macos|windows|linux|android --cpu arm64|x86_64 --instruction neon|scalar|sse|avx|avx2|avx512 --output çıktı') end
local f=assert(io.open(path,'rb')); local source=f:read('a'); f:close()

local runtime_common=[[
işlev hata_kodu():i64 { dön i64(i32_oku(__t_errno(),0)); }
işlev hata_sıfırla():i64 { i32_yaz(__t_errno(),0,i32(0));dön 0; }

işlev __t_hat(kare:i64,dolu:u64,maske:u64):u64 {
    taş:=u64(1)<<u64(kare);o:=dolu&maske;
    dön ((o-(taş<<u64(1))) ^ bit_ters(bit_ters(o)-(bit_ters(taş)<<u64(1)))) & maske;
}
işlev satranç_kale(kare:i64,dolu:u64):u64 {
    eğer kare<0 || kare>63 { dön u64(0); }
    sıra:=u64(255)<<u64(kare&56);dikey:=u64(0x0101010101010101)<<u64(kare&7);
    dön __t_hat(kare,dolu,sıra) | __t_hat(kare,dolu,dikey);
}
işlev satranç_fil(kare:i64,dolu:u64):u64 {
    eğer kare<0 || kare>63 { dön u64(0); }
    d:=(kare/8)-(kare&7);a:=(kare/8)+(kare&7)-7;
    çapraz:=u64(0x8040201008040201);ters:=u64(0x0102040810204080);
    eğer d>=0 { çapraz=çapraz<<u64(d*8); } yoksa { çapraz=çapraz>>u64(-d*8); }
    eğer a>=0 { ters=ters<<u64(a*8); } yoksa { ters=ters>>u64(-a*8); }
    dön __t_hat(kare,dolu,çapraz) | __t_hat(kare,dolu,ters);
}
işlev satranç_at(kare:i64):u64 {
    eğer kare<0 || kare>63 { dön u64(0); }
    b:=u64(1)<<u64(kare);a:=u64(0xfefefefefefefefe);h:=u64(0x7f7f7f7f7f7f7f7f);
    ab:=u64(0xfcfcfcfcfcfcfcfc);gh:=u64(0x3f3f3f3f3f3f3f3f);
    dön ((b<<u64(17))&a)|((b<<u64(15))&h)|((b<<u64(10))&ab)|((b<<u64(6))&gh)
       |((b>>u64(15))&a)|((b>>u64(17))&h)|((b>>u64(6))&ab)|((b>>u64(10))&gh);
}
işlev satranç_şah(kare:i64):u64 {
    eğer kare<0 || kare>63 { dön u64(0); }
    b:=u64(1)<<u64(kare);a:=u64(0xfefefefefefefefe);h:=u64(0x7f7f7f7f7f7f7f7f);
    yatay:=((b<<u64(1))&a)|((b>>u64(1))&h);geniş:=yatay|b;
    dön yatay|(geniş<<u64(8))|(geniş>>u64(8));
}
işlev satranç_piyon(kare:i64,renk:i64):u64 {
    eğer kare<0 || kare>63 { dön u64(0); }
    b:=u64(1)<<u64(kare);a:=u64(0xfefefefefefefefe);h:=u64(0x7f7f7f7f7f7f7f7f);
    eğer renk==0 { dön ((b<<u64(9))&a)|((b<<u64(7))&h); }
    dön ((b>>u64(7))&a)|((b>>u64(9))&h);
}
işlev enaz(a:i64,b:i64):i64 { eğer a<b { dön a; } dön b; }
işlev ençok(a:i64,b:i64):i64 { eğer a>b { dön a; } dön b; }
işlev sınırla(x:i64,a:i64,b:i64):i64 { dön ençok(a,enaz(x,b)); }

işlev kaydır_kırp_i16_u8(dst:adres,src:adres,n:i64,k:i64,üst:i64):i64 {
    eğer n<0 || k<0 || k>15 || üst<0 || üst>255 { dön -1; }
    için(i:=0;i<n;i+=1) {
        v:=i64(i16_oku(src,i)); eğer v<0 { v=0; }
        v=v>>k; eğer v>üst { v=üst; } bayt_yaz(dst,i,v);
    }
    dön 0;
}

işlev böl_ekle_i32_u8(dst:adres,src:adres,n:i64,bölen:i64,ek:i64):i64 {
    eğer n<0 || bölen<1 || bölen>2147483647 { dön -1; }
    için(i:=0;i<n;i+=1) { bayt_yaz(dst,i,i64(i32_oku(src,i))/bölen+ek); }
    dön 0;
}
işlev karışım4_i32(dst:adres,a:adres,b:adres,c:adres,d:adres,n:i64,w0:i64,w1:i64,w2:i64,w3:i64):i64 {
    eğer n<0 { dön -1; }
    için(i:=0;i<n;i+=1) {
        v:=i64(i32_oku(a,i))*w0+i64(i32_oku(b,i))*w1+i64(i32_oku(c,i))*w2+i64(i32_oku(d,i))*w3;
        i32_yaz(dst,i,i32(v));
    }
    dön 0;
}

işlev __t_array_alloc(n:i64, genişlik:i64):adres {
    eğer n < 0 || u64(n) > u64(9223372036854775807) / u64(genişlik) { dön 0; }
    dön bellek_ayır(n * genişlik);
}
işlev bellek_sıfırla(p:adres, n:i64):adres { dön __t_memset(p, 0, n); }
işlev metin_eşit(a:adres, b:adres):i64 { dön __t_strcmp(a,b)==0; }
işlev metin_başlar(a:adres, önek:adres):i64 { dön __t_strncmp(a,önek,metin_uzunluğu(önek))==0; }
işlev sayı_metin(tampon:adres, değer:i64):i64 {
    geçici:=dizi(32); n:=0; x:=u64(değer); negatif:=değer<0;
    eğer negatif { x=u64(0)-x; }
    iken 1 {
        bayt_yaz(geçici,n,i64(x%u64(10))+48);n=n+1;x=x/u64(10);
        eğer x==u64(0) { kır; }
    }
    boy:=n+negatif;i:=0;
    eğer negatif { bayt_yaz(tampon,0,45);i=1; }
    iken n>0 { n=n-1;bayt_yaz(tampon,i,bayt_oku(geçici,n));i=i+1; }
    bayt_yaz(tampon,boy,0);dön boy;
}
işlev sayı_yazdır(n:i64):i64 { b:=dizi(32);sayı_metin(b,n);dön satır_yaz(b); }
işlev uci_satır_oku(p:adres, kapasite:i64):i64 {
    eğer kapasite<1 { dön -1; }
    n:=0;taştı:=0;c:=karakter_oku();
    iken c != -1 && c != 10 {
        eğer c!=13 {
            eğer n<kapasite-1 { bayt_yaz(p,n,c);n=n+1; } yoksa { taştı=1; }
        }
        c=karakter_oku();
    }
    bayt_yaz(p,n,0);
    eğer taştı { bayt_yaz(p,0,0);dön -1; }
    eğer c == -1 && n == 0 { dön 0; }
    dön 1;
}
işlev döndür_sola(x:u64, n:i64):u64 {
    s:=u64(n&63);dön (x<<s) | (x>>((u64(64)-s)&u64(63)));
}
işlev rastgele64(durum:adres):u64 {
    x:=u64_oku(durum,0)+u64(0x9e3779b97f4a7c15);u64_yaz(durum,0,x);
    x=(x^(x>>u64(30)))*u64(0xbf58476d1ce4e5b9);
    x=(x^(x>>u64(27)))*u64(0x94d049bb133111eb);
    dön x^(x>>u64(31));
}
işlev kilit_al(p:adres):i64 {
    iken atomik_kıyas_değiştir(p,0,1)!=0 {
        iken atomik_oku(p)!=0 { işlemci_bekle(); }
    }
    dön 0;
}
işlev kilit_bırak(p:adres):i64 { dön atomik_yaz(p,0); }
işlev nokta_i16(a:adres,b:adres,n:i64):i64 {
    toplam:=0;i:=0;
    iken n-i>=8 { toplam=toplam+nokta8_i16(adres_ekle(a,i*2),adres_ekle(b,i*2));i=i+8; }
    iken i<n { toplam=toplam+i64(i16_oku(a,i))*i64(i16_oku(b,i));i=i+1; }
    dön toplam;
}

işlev dosya_oku(p:adres, n:i64, f:dosya):i64 { dön __t_fread(p, 1, n, f); }
işlev dosya_yaz(p:adres, n:i64, f:dosya):i64 { dön __t_fwrite(p, 1, n, f); }

işlev standart_çıktı_aç():dosya {
    fd:=__t_dup(1);eğer fd<0 { dön 0; }
    f:=__t_fdopen(fd,"wb");eğer f==0 { __t_close(fd); } dön f;
}
]]
local runtime_mac=[[
işlev mutex_kur(p:adres):i64 { dön __t_mutex_init(p,0); }
işlev mutex_al(p:adres):i64 { dön __t_mutex_lock(p); }
işlev mutex_bırak(p:adres):i64 { dön __t_mutex_unlock(p); }
işlev mutex_sil(p:adres):i64 { dön __t_mutex_destroy(p); }
işlev koşul_kur(p:adres):i64 { dön __t_cond_init(p,0); }
işlev koşul_bekle(p:adres,kilit:adres):i64 { dön __t_cond_wait(p,kilit); }
işlev koşul_uyandır(p:adres):i64 { dön __t_cond_signal(p); }
işlev koşul_hepsini_uyandır(p:adres):i64 { dön __t_cond_broadcast(p); }
işlev koşul_sil(p:adres):i64 { dön __t_cond_destroy(p); }

işlev dosya_eşle(f:dosya, n:i64):adres {
    eğer n<=0 { dön 0; }
    p:=__t_mmap(0,n,1,2,__t_fileno(f),0);
    eğer adres_bitleri(p)==u64(-1) { dön 0; }
    dön p;
}
işlev dosya_eşlemeyi_bırak(p:adres,n:i64):i64 { dön __t_munmap(p,n); }

işlev hizalı_ayır(n:i64,hiza:i64):adres {
    eğer n<0 || hiza<8 || (hiza&(hiza-1))!=0 { dön 0; }
    sonuç:=dizi(8);adres_yaz(sonuç,0,0);
    eğer __t_posix_memalign(sonuç,hiza,n)!=0 { dön 0; }
    dön adres_oku(sonuç,0);
}
işlev hizalı_bırak(p:adres):i64 { dön bellek_bırak(p); }
işlev uyu_ns(n:i64):i64 {
    eğer n<0 { dön -1; }
    t:=dizi(16);sayı_yaz(t,0,n/1000000000);sayı_yaz(t,1,n%1000000000);
    iken __t_nanosleep(t,t)!=0 { eğer i32_oku(__t_errno(),0)!=i32(4) { dön -1; } }
    dön 0;
}

işlev iş_başlat(kayıt:adres, giriş:işçi, veri:adres):i64 {
    dön __t_pthread_create(kayıt, 0, giriş, veri);
}
işlev iş_bekle(kayıt:adres):i64 {
    dön __t_pthread_join(sayı_oku(kayıt, 0), 0);
}
]]
runtime_mac=runtime_mac..[[
işlev zaman_ns():i64 {
    t:=dizi(16);
    eğer __t_clock_gettime(]]..(linux and '1' or '6')..[[,t)!=0 { dön -1; }
    dön sayı_oku(t,0)*1000000000+sayı_oku(t,1);
}
]]..(linux and [[
işlev işlemci_sayısı():i64 { dön __t_get_nprocs(); }
]] or [[
işlev işlemci_sayısı():i64 {
    n:=dizi(8);boy:=dizi(8);sayı_yaz(boy,0,4);
    eğer __t_sysctlbyname("hw.logicalcpu",n,boy,0,0)!=0 { dön -1; }
    dön i64(i32_oku(n,0));
}
]])
local runtime_windows=[[
işlev dosya_konumu(f:dosya):i64 {
    p:=dizi(8);eğer __t_fgetpos(f,p)!=0 { dön -1; } dön sayı_oku(p,0);
}
işlev mutex_kur(p:adres):i64 { dön __t_srw_init(p); }
işlev mutex_al(p:adres):i64 { dön __t_srw_lock(p); }
işlev mutex_bırak(p:adres):i64 { dön __t_srw_unlock(p); }
işlev mutex_sil(p:adres):i64 { dön 0; }
işlev koşul_kur(p:adres):i64 { dön __t_cv_init(p); }
işlev koşul_bekle(p:adres,kilit:adres):i64 {
    eğer __t_cv_wait(p,kilit,4294967295,0)==0 { dön -1; } dön 0;
}
işlev koşul_uyandır(p:adres):i64 { dön __t_cv_wake(p); }
işlev koşul_hepsini_uyandır(p:adres):i64 { dön __t_cv_wake_all(p); }
işlev koşul_sil(p:adres):i64 { dön 0; }

işlev dosya_eşle(f:dosya, n:i64):adres {
    eğer n<=0 { dön 0; }
    h:=__t_create_mapping(__t_oshandle(__t_fileno(f)),0,2,0,0,0);
    eğer h==0 { dön 0; }
    p:=__t_map_view(h,4,0,0,n);__t_close(h);dön p;
}
işlev dosya_eşlemeyi_bırak(p:adres,n:i64):i64 {
    eğer __t_unmap_view(p)==0 { dön -1; } dön 0;
}

işlev hizalı_ayır(n:i64,hiza:i64):adres {
    eğer n<0 || hiza<8 || (hiza&(hiza-1))!=0 { dön 0; }
    dön __t_aligned_malloc(n,hiza);
}
işlev hizalı_bırak(p:adres):i64 { dön __t_aligned_free(p); }
işlev uyu_ns(n:i64):i64 {
    eğer n<0 || n>4294967294000000 { dön -1; }
    __t_sleep(n/1000000 + i64(n%1000000!=0));dön 0;
}
işlev zaman_ns():i64 {
    c:=dizi(8);f:=dizi(8);
    eğer __t_qpc(c)==0 || __t_qpf(f)==0 { dön -1; }
    x:=sayı_oku(c,0);hz:=sayı_oku(f,0);
    eğer hz<=0 || hz>1000000000 { dön -1; }
    dön (x/hz)*1000000000 + ((x%hz)*1000000000)/hz;
}
işlev işlemci_sayısı():i64 { dön __t_cpu_count(65535); }

işlev iş_başlat(kayıt:adres, giriş:işçi, veri:adres):i64 {
    h := __t_beginthreadex(0, 0, giriş, veri, 0, 0);
    eğer h == 0 { dön -1; }
    sayı_yaz(kayıt, 0, h);
    dön 0;
}
işlev iş_bekle(kayıt:adres):i64 {
    h := sayı_oku(kayıt, 0);
    r := __t_wait(h, 4294967295);
    eğer r != 0 { dön i64(r); }
    eğer __t_close(h) == 0 { dön -1; }
    dön 0;
}
işlev __t_giriş():i64 { __t_exit(ana()); dön 0; }
]]
runtime_common=runtime_common..[[

işlev nokta_u8_i8_i32(a:adres,b:adres,n:i64):i32 { dön i32(nokta_u8_i8(a,b,n)); }
işlev yoğun_u8_i8_i32(çıktı:adres,girdi:adres,ağırlık:adres,sapma:adres,giriş:i64,çıkış:i64):i64 {
    eğer giriş<0 || çıkış<0 || (çıkış!=0 && giriş>9223372036854775807/çıkış) || çıkış>2305843009213693951 { dön -1; }
    için (o:=0;o<çıkış;o+=1) {
        b:=seç(sapma==0,i32(0),i32_oku(sapma,o));
        i32_yaz(çıktı,o,i32(i64(b)+i64(nokta_u8_i8_i32(girdi,adres_ekle(ağırlık,o*giriş),giriş))));
    } dön 0;
}

işlev __t_indis4_düz(x:adres,n:i64,dst:adres,tablo:adres):i64 {
    eğer n<0 || n%4!=0 || n>262144 { dön -1; }
    adet:=0;
    için(g:=0;g<n/4;g+=1) { u16_yaz(dst,adet,u16(g)); adet+=u32_oku(x,g)!=u32(0); }
    dön adet;
}

işlev __t_satır_çarp_kırp_indis4_düz(dst:adres,a:adres,n:i64,indis:adres,tablo:adres,grup_taban:i64,ek:adres,ne:i64):i64 {
    eğer n<0 || n%4!=0 || n>1024 || ne<0 || grup_taban<0 || grup_taban>65536 || grup_taban+n/4>65536 { dön -1; }
    tmp:=yerel_dizi(i16,2048);
    satır_topla_çıkar_i8_i16(adres(tmp),a,2*n,ek,ne,ek,0);
    dön çarp_kırp_indis4_i16_u8(dst,adres(tmp),adres_ekle(adres(tmp),2*n),n,indis,tablo,grup_taban);
}
işlev __t_çarp_kırp_indis4_düz(dst:adres,a:adres,b:adres,n:i64,indis:adres,tablo:adres,grup_taban:i64):i64 {
    eğer n<0 || n%4!=0 || n>262144 || grup_taban<0 || grup_taban>65536 || grup_taban+n/4>65536 { dön -1; }
    adet:=0;
    için(g:=0;g<n/4;g+=1) {
        p:=u32(0);
        için(j:=0;j<4;j+=1) {
            i:=g*4+j;
            x:=i64(i16_oku(a,i)); y:=i64(i16_oku(b,i));
            x=seç(x<0,0,seç(x>255,255,x));
            y=seç(y<0,0,seç(y>255,255,y));
            v:=(x*y)>>8;
            bayt_yaz(dst,i,v);
            p=p|(u32(v)<<u32(j*8));
        }
        u16_yaz(indis,adet,u16(grup_taban+g));
        adet+=p!=u32(0);
    }
    dön adet;
}

işlev __t_satırlar_i8_i16_düz(dst:adres,src:adres,n:i64,ek:adres,ne:i64,çıkar:adres,nc:i64):i64 {
    eğer n<0 || ne<0 || nc<0 { dön -1; }
    için(i:=0;i<n;i+=1) {
        v:=i64(i16_oku(src,i));
        için(j:=0;j<ne;j+=1) { v+=i64(i8_oku(adres_oku(ek,j),i)); }
        için(j:=0;j<nc;j+=1) { v-=i64(i8_oku(adres_oku(çıkar,j),i)); }
        i16_yaz(dst,i,i16(v));
    }
    dön 0;
}

işlev __t_satırlar_karma_düz(dst:adres,src:adres,n:i64,ek:adres,çıkar:adres,sayılar:adres):i64 {
    ne:=sayı_oku(sayılar,0); nc:=sayı_oku(sayılar,1); pe:=sayı_oku(sayılar,2); pc:=sayı_oku(sayılar,3);
    eğer n<0 || pe<0 || pc<0 || ne<pe || nc<pc { dön -1; }
    satır_topla_çıkar_i16(dst,src,n,ek,pe,çıkar,pc);
    dön satır_topla_çıkar_i8_i16(dst,dst,n,adres_ekle(ek,pe*8),ne-pe,adres_ekle(çıkar,pc*8),nc-pc);
}
işlev __t_satırlar_i16_düz(dst:adres,src:adres,n:i64,ek:adres,ne:i64,çıkar:adres,nc:i64):i64 {
    eğer n<0 || ne<0 || nc<0 { dön -1; }
    için(i:=0;i<n;i+=1) {
        v:=i64(i16_oku(src,i));
        için(j:=0;j<ne;j+=1) { v+=i64(i16_oku(adres_oku(ek,j),i)); }
        için(j:=0;j<nc;j+=1) { v-=i64(i16_oku(adres_oku(çıkar,j),i)); }
        i16_yaz(dst,i,i16(v));
    }
    dön 0;
}
işlev __t_seyrek_blok_düz(dst:adres,x:adres,w:adres,b:adres,n:i64,m:i64):i64 {
    eğer n<0 || n%4!=0 || m<=0 || m%16!=0 { dön -1; }
    için(o:=0;o<m;o+=1) { i32_yaz(dst,o,i32_oku(b,o)); }
    için(g:=0;g<n/4;g+=1) {
        eğer u32_oku(x,g)==u32(0) { sürdür; }
        için(o:=0;o<m;o+=1) {
            top:=i64(i32_oku(dst,o));
            için(j:=0;j<4;j+=1) { top+=i64(bayt_oku(x,g*4+j))*i64(i8_oku(w,(g*m+o)*4+j)); }
            i32_yaz(dst,o,i32(top));
        }
    }
    dön 0;
}

işlev __t_seyrek_karma_indis_düz(dst:adres,x:adres,w:adres,b:adres,n:i64,m:i64,indis:adres,adet:i64):i64 {
    eğer n<0 || n%4!=0 || m!=32 || adet<0 || adet>n/4 { dön -1; }
    için(o:=0;o<m;o+=1) { i32_yaz(dst,o,i32_oku(b,o)); }
    için(k:=0;k<adet;k+=1) {
        g:=i64(u16_oku(indis,k)); p:=adres_oku(w,g);
        geniş:=i64(adres_bitleri(p)&u64(1)); p=adres_ekle(p,-geniş);
        için(o:=0;o<m;o+=1) {
            top:=i64(i32_oku(dst,o));
            için(j:=0;j<4;j+=1) {
                v:=0;
                eğer geniş { v=i64(i16_oku(p,(j/2*m+o)*2+j%2)); }
                yoksa { v=i64(i8_oku(p,o*4+j)); }
                top+=i64(bayt_oku(x,g*4+j))*v;
            }
            i32_yaz(dst,o,i32(top));
        }
    }
    dön 0;
}
işlev __t_seyrek_çift_indis_düz(dst:adres,x:adres,w:adres,b:adres,n:i64,m:i64,indis:adres,adet:i64):i64 {
    eğer n<0 || n%4!=0 || m!=32 || adet<0 || adet>n/4 { dön -1; }
    için(o:=0;o<m;o+=1) { i32_yaz(dst,o,i32_oku(b,o)); }
    için(k:=0;k<adet;k+=1) {
        g:=i64(u16_oku(indis,k));
        için(o:=0;o<m;o+=1) {
            top:=i64(i32_oku(dst,o));
            için(j:=0;j<4;j+=1) { top+=i64(bayt_oku(x,g*4+j))*i64(i16_oku(w,((g*2+j/2)*m+o)*2+j%2)); }
            i32_yaz(dst,o,i32(top));
        }
    }
    dön 0;
}
işlev __t_yoğun_çift_düz(dst:adres,x:adres,w:adres,b:adres,n:i64,m:i64):i64 {
    eğer n<0 || n%4!=0 || m!=16 { dön -1; }
    için(o:=0;o<m;o+=1) {
        top:=i64(i32_oku(b,o));
        için(i:=0;i<n;i+=1) { top+=i64(bayt_oku(x,i))*i64(i16_oku(w,((i/4*2+i%4/2)*m+o)*2+i%2)); }
        i32_yaz(dst,o,i32(top));
    }
    dön 0;
}
işlev __t_seyrek_blok_indis_düz(dst:adres,x:adres,w:adres,b:adres,n:i64,m:i64,indis:adres,adet:i64):i64 {
    eğer n<0 || n%4!=0 || m<=0 || m%16!=0 || adet<0 || adet>n/4 { dön -1; }
    için(o:=0;o<m;o+=1) { i32_yaz(dst,o,i32_oku(b,o)); }
    için(k:=0;k<adet;k+=1) {
        g:=i64(u16_oku(indis,k));
        için(o:=0;o<m;o+=1) {
            top:=i64(i32_oku(dst,o));
            için(j:=0;j<4;j+=1) { top+=i64(bayt_oku(x,g*4+j))*i64(i8_oku(w,(g*m+o)*4+j)); }
            i32_yaz(dst,o,i32(top));
        }
    }
    dön 0;
}

işlev __t_yoğun_blok_düz(çıktı:adres,girdi:adres,ağırlık:adres,sapma:adres,giriş:i64,çıkış:i64):i64 {
    eğer giriş<0 || giriş%8!=0 || çıkış<=0 || çıkış%16!=0 { dön -1; }
    grup:=giriş/4;
    için (ob:=0;ob<çıkış/16;ob+=1) {
        için (o:=0;o<16;o+=1) {
            top:=i64(i32_oku(sapma,ob*16+o));
            için (g:=0;g<grup;g+=1) {
                w:=adres_ekle(ağırlık,((ob*grup+g)*16+o)*4);
                için (j:=0;j<4;j+=1) { top+=(bayt_oku(girdi,g*4+j)-128)*i64(i8_oku(w,j)); }
            }
            i32_yaz(çıktı,ob*16+o,i32(top));
        }
    } dön 0;
}

işlev __t_karışım_düz(dst:adres,kaynak:adres,adım:i64,n:i64,ağırlık:adres,m:i64):i64 {
    eğer n<0 || n%16!=0 || m<=0 { dön -1; }
    için (i:=0;i<n;i+=1) {
        v:=0;
        için (k:=0;k<m;k+=1) { v+=i64(i32_oku(adres_ekle(kaynak,k*adım),i))*sayı_oku(ağırlık,k); }
        i32_yaz(dst,i,i32(v));
    } dön 0;
}

işlev __t_topla_çıkar_i16_düz(dst:adres,src:adres,ekle:adres,çıkar:adres,n:i64):i64 {
    eğer n<0 { dön -1; }
    için (i:=0;i<n;i+=1) { i16_yaz(dst,i,i16(i64(i16_oku(src,i))+i64(i16_oku(ekle,i))-i64(i16_oku(çıkar,i)))); } dön 0;
}
işlev __t_taşlar_havuz_i16_düz(satırlar:adres,sayılar:adres,adet:i64,toplam:adres,enb:adres):i64 {
    için (i:=0;i<32;i+=1) { i32_yaz(toplam,i,i32(0)); i16_yaz(enb,i,i16(0)); }
    satır:=0;
    için (t:=0;t<adet;t+=1) {
        n:=bayt_oku(sayılar,t);
        için (i:=0;i<32;i+=1) { v:=0; için (r:=0;r<n;r+=1) { v=v+i64(i16_oku(adres_oku(satırlar,satır+r),i)); } eğer v<0 { v=0; } i32_yaz(toplam,i,i32(i64(i32_oku(toplam,i))+v)); eğer v>i64(i16_oku(enb,i)) { i16_yaz(enb,i,i16(v)); } }
        satır+=n;
    }
    dön 0;
}
işlev __t_taş_havuz_i16_düz(satırlar:adres,adet:i64,toplam:adres,enb:adres):i64 {
    için (i:=0;i<32;i+=1) { v:=0; için (j:=0;j<adet;j+=1) { v=v+i64(i16_oku(adres_oku(satırlar,j),i)); } eğer v<0 { v=0; } i32_yaz(toplam,i,i32(i64(i32_oku(toplam,i))+v)); eğer v>i64(i16_oku(enb,i)) { i16_yaz(enb,i,i16(v)); } } dön 0;
}
işlev __t_havuz_i16_düz(h:adres,toplam:adres,enb:adres,n:i64):i64 {
    için (i:=0;i<n;i+=1) { v:=i64(i16_oku(h,i)); eğer v<0 { v=0; } i16_yaz(h,i,i16(v)); i32_yaz(toplam,i,i32(i64(i32_oku(toplam,i))+v)); eğer v>i64(i16_oku(enb,i)) { i16_yaz(enb,i,i16(v)); } } dön 0;
}
işlev __t_yoğun_i16_düz(y:adres,x:adres,w:adres,giriş:i64,çıkış:i64):i64 {
    için (o:=0;o<çıkış;o+=1) { t:=0; için (i:=0;i<giriş;i+=1) { t=t+i64(i16_oku(x,i))*i64(i16_oku(w,o*giriş+i)); } i32_yaz(y,o,i32(t)); } dön 0;
}
işlev __t_ekle_relu512_i32_i16_düz(dst:adres,src:adres,sapma:adres,n:i64):i64 {
    eğer n<0 || n%8!=0 { dön -1; }
    için (i:=0;i<n;i+=1) { v:=i64(i32_oku(src,i))+i64(i32_oku(sapma,i)); i16_yaz(dst,i,i16(seç(v<0,0,v/512))); }
    dön 0;
}
işlev __t_topla_çıkar_i32_düz(dst:adres,src:adres,ekle:adres,çıkar:adres,n:i64):i64 {
    eğer n<0 { dön -1; }
    için (i:=0;i<n;i+=1) { i32_yaz(dst,i,i32(i64(i32_oku(src,i))+i64(i32_oku(ekle,i))-i64(i32_oku(çıkar,i)))); } dön 0;
}
işlev seyrek_indis_u8(girdi:adres,n:i64,indis:adres,kapasite:i64):i64 {
    eğer n<0 || n>4294967295 || kapasite<0 { dön -1; } k:=0;
    için (i:=0;i<n;i+=1) {
        eğer u8_oku(girdi,i)!=u8(0) {
            eğer k>=kapasite { dön -1; } u32_yaz(indis,k,u32(i));k+=1;
        }
    } dön k;
}
işlev seyrek_u8_i8_i32(çıktı:adres,girdi:adres,ağırlık:adres,sapma:adres,giriş:i64,çıkış:i64):i64 {
    eğer giriş<0 || çıkış<0 || (çıkış!=0 && giriş>9223372036854775807/çıkış) || çıkış>2305843009213693951 { dön -1; }
    eğer çıkış==0 { dön 0; }
    eğer sapma==0 { bellek_sıfırla(çıktı,çıkış*4); } yoksa { bellek_taşı(çıktı,sapma,çıkış*4); }
    için (i:=0;i<giriş;i+=1) {
        x:=i64(u8_oku(girdi,i));eğer x!=0 { katla_u8_i8_i32(çıktı,adres_ekle(ağırlık,i*çıkış),çıkış,x); }
    } dön 0;
}
işlev seyrek_indis_u8_i8_i32(çıktı:adres,girdi:adres,ağırlık:adres,sapma:adres,giriş:i64,çıkış:i64,indis:adres,adet:i64):i64 {
    eğer giriş<0 || giriş>4294967295 || çıkış<0 || adet<0 || adet>giriş || (çıkış!=0 && giriş>9223372036854775807/çıkış) || çıkış>2305843009213693951 { dön -1; }
    için (j:=0;j<adet;j+=1) { eğer i64(u32_oku(indis,j))>=giriş { dön -1; } }
    eğer çıkış==0 { dön 0; }
    eğer sapma==0 { bellek_sıfırla(çıktı,çıkış*4); } yoksa { bellek_taşı(çıktı,sapma,çıkış*4); }
    için (j:=0;j<adet;j+=1) {
        i:=i64(u32_oku(indis,j));x:=i64(u8_oku(girdi,i));
        eğer x!=0 { katla_u8_i8_i32(çıktı,adres_ekle(ağırlık,i*çıkış),çıkış,x); }
    } dön 0;
}
]]

runtime_common=runtime_common..[[
genel __t_argc:i64=0;
genel __t_argv:adres=0;
işlev argüman_sayısı():i64 { dön __t_argc; }
]]
if windows then runtime_windows=runtime_windows..[[
işlev dosya_aç_utf8(yol:adres,kip:adres,tampon:adres,kapasite:i64):dosya {
    n:=__t_utf8_wide(65001,8,yol,-1,0,0);m:=__t_utf8_wide(65001,8,kip,-1,0,0);
    eğer n<=0 || m<=0 || kapasite<(n+m)*2 { dön 0; }
    son:=adres_ekle(tampon,n*2);
    eğer __t_utf8_wide(65001,8,yol,-1,tampon,n)!=n || __t_utf8_wide(65001,8,kip,-1,son,m)!=m { dön 0; }
    dön __t_wfopen(tampon,son);
}
işlev __t_args_init():i64 {
    env:adres:=0;info:i32:=i32(0);n:i32:=i32(0);
    r:=__t_wgetmainargs(&n,&__t_argv,&env,0,&info);
    eğer r!=0 { dön -1; } __t_argc=i64(n);dön 0;
}
işlev argüman_boyu(i:i64):i64 {
    eğer i<0 || i>=__t_argc { dön -1; }
    n:=__t_wide_utf8(65001,128,adres_oku(__t_argv,i),-1,0,0,0,0);
    eğer n<=0 { dön -1; } dön n-1;
}
işlev argüman_oku(i:i64,p:adres,kapasite:i64):i64 {
    n:=argüman_boyu(i);eğer n<0 || kapasite<=n || kapasite>2147483647 { dön -1; }
    r:=__t_wide_utf8(65001,128,adres_oku(__t_argv,i),-1,p,kapasite,0,0);
    eğer r<=0 { dön -1; } dön r-1;
}
işlev iş_başlat_boy(kayıt:adres,giriş:işçi,veri:adres,boy:i64):i64 {
    eğer boy<=0 || boy>4294967295 { dön -1; }
    h:=__t_beginthreadex(0,boy,giriş,veri,65536,0);eğer h==0 { dön -1; }
    sayı_yaz(kayıt,0,h);dön 0;
}
işlev iş_bağla(grup:i64,maske:u64):i64 {
    eğer grup<0 || grup>65535 || maske==u64(0) { dön -1; }
    a:=dizi(16);bellek_sıfırla(a,16);u64_yaz(a,0,maske);u16_yaz(a,4,u16(grup));
    eğer __t_affinity(-2,a,0)==0 { dön -1; } dön 0;
}
işlev iş_maskesi(grup:i64):u64 {
    a:=dizi(16);eğer __t_get_affinity(-2,a)==0 { dön u64(0); }
    eğer i64(u16_oku(a,4))!=grup { dön u64(0); } dön u64_oku(a,0);
}
işlev bölge_ayır(n:i64):adres { eğer n<=0 { dön 0; } dön __t_virtual_alloc(0,n,12288,4); }
işlev bölge_bırak(p:adres,n:i64):i64 { eğer p==0 || n<=0 { dön -1; } eğer __t_virtual_free(p,0,32768)==0 { dön -1; } dön 0; }
işlev numa_ayır(n:i64,düğüm:i64):adres {
    eğer n<=0 || düğüm<0 || düğüm>65535 { dön 0; }
    dön __t_numa_alloc(-1,0,n,12288,4,düğüm);
}
işlev büyük_sayfa_ayır(n:i64,üs:i64):adres {
    eğer üs<12 || üs>30 || n<=0 { dön 0; }
    boy:=1<<üs;eğer n%boy!=0 || __t_large_min()!=boy { dön 0; }
    dön __t_virtual_alloc(0,n,536883200,4);
}
işlev büyük_sayfa_öner(p:adres,n:i64):i64 { dön -1; }
işlev sistem_hata():i64 { dön i64(__t_last_error()); }
]] else
runtime_mac=runtime_mac..[[
işlev dosya_aç_utf8(yol:adres,kip:adres,tampon:adres,kapasite:i64):dosya { dön dosya_aç(yol,kip); }
işlev __t_main(n:i64,v:adres):i64 { __t_argc=n;__t_argv=v;dön ana(); }
işlev argüman_boyu(i:i64):i64 { eğer i<0 || i>=__t_argc { dön -1; } dön metin_uzunluğu(adres_oku(__t_argv,i)); }
işlev argüman_oku(i:i64,p:adres,kapasite:i64):i64 {
    n:=argüman_boyu(i);eğer n<0 || kapasite<=n { dön -1; }
    bellek_kopyala(p,adres_oku(__t_argv,i),n+1);dön n;
}
işlev iş_başlat_boy(kayıt:adres,giriş:işçi,veri:adres,boy:i64):i64 {
    eğer boy<=0 { dön -1; } a:=dizi(64);r:=__t_attr_init(a);eğer r!=0 { dön r; }
    ertele { __t_attr_destroy(a); }
    r=__t_attr_stack(a,boy);eğer r!=0 { dön r; }
    dön __t_pthread_create(kayıt,a,giriş,veri);
}
işlev bölge_bırak(p:adres,n:i64):i64 { eğer p==0 || n<=0 { dön -1; } dön __t_munmap(p,n); }
işlev sistem_hata():i64 { dön hata_kodu(); }
]]..(linux and [[
işlev bölge_ayır(n:i64):adres {
    eğer n<=0 { dön 0; } p:=__t_mmap(0,n,3,34,-1,0);eğer adres_bitleri(p)==u64(-1) { dön 0; } dön p;
}
işlev iş_bağla(grup:i64,maske:u64):i64 {
    eğer grup<0 || grup>=1024 || maske==u64(0) { dön -1; }
    a:=dizi(8192);bellek_sıfırla(a,8192);u64_yaz(a,grup,maske);dön __t_set_affinity(0,8192,a);
}
işlev iş_maskesi(grup:i64):u64 {
    eğer grup<0 || grup>=1024 { dön u64(0); }
    a:=dizi(8192);bellek_sıfırla(a,8192);eğer __t_get_affinity(0,8192,a)!=0 { dön u64(0); } dön u64_oku(a,grup);
}
işlev numa_ayır(n:i64,düğüm:i64):adres {
    eğer n<=0 || düğüm<0 || düğüm>=65536 { dön 0; }
    a:=dizi(8192);bellek_sıfırla(a,8192);u64_yaz(a,düğüm/64,u64(1)<<u64(düğüm%64));
    p:=bölge_ayır(n);eğer p==0 { dön 0; }
    eğer __t_syscall(]]..(target=='arm64' and '235' or '237')..[[,p,n,1,a,düğüm+1,0)!=0 { hata:=hata_kodu();bölge_bırak(p,n);i32_yaz(__t_errno(),0,i32(hata));dön 0; }
    dön p;
}
işlev büyük_sayfa_ayır(n:i64,üs:i64):adres {
    eğer üs<12 || üs>30 || n<=0 { dön 0; } boy:=1<<üs;eğer n%boy!=0 { dön 0; }
    p:=__t_mmap(0,n,3,34|262144|(üs<<26),-1,0);eğer adres_bitleri(p)==u64(-1) { dön 0; } dön p;
}

işlev büyük_sayfa_öner(p:adres,n:i64):i64 {
    eğer p==0 || n<=0 { dön -1; }
    dön __t_syscall(]]..(target=='arm64' and '233' or '28')..[[,p,n,14,0,0,0);
}
]] or [[
işlev bölge_ayır(n:i64):adres {
    eğer n<=0 { dön 0; } p:=__t_mmap(0,n,3,4098,-1,0);eğer adres_bitleri(p)==u64(-1) { dön 0; } dön p;
}

işlev iş_bağla(grup:i64,maske:u64):i64 { i32_yaz(__t_errno(),0,i32(45));dön -1; }
işlev iş_maskesi(grup:i64):u64 { i32_yaz(__t_errno(),0,i32(45));dön u64(0); }
işlev numa_ayır(n:i64,düğüm:i64):adres { i32_yaz(__t_errno(),0,i32(45));dön 0; }
işlev büyük_sayfa_ayır(n:i64,üs:i64):adres {
    eğer üs!=21 || n<=0 || n%2097152!=0 { dön 0; }
    p:=__t_mmap(0,n,3,4098,131072,0);eğer adres_bitleri(p)==u64(-1) { dön 0; } dön p;
}
işlev büyük_sayfa_öner(p:adres,n:i64):i64 { dön -1; }
]])
end

if target=='arm64' then
  if linux then
    runtime_common=runtime_common..[[
işlev __t_arm_features():u64 {
    dön u64(32)|seç((__t_getauxval(u64(16))&u64(1048576))!=u64(0),u64(64),u64(0))|
        seç((__t_getauxval(u64(26))&u64(8192))!=u64(0),u64(512),u64(0));
}
]]
  else
    runtime_common=runtime_common..[[
işlev __t_arm_features():u64 {
    değer:i32:=i32(0); boy:u64:=u64(4);
    özellik:=u64(32);
    eğer __t_sysctlbyname("hw.optional.arm.FEAT_DotProd",&değer,&boy,0,0)==0 && değer!=i32(0) { özellik|=u64(64); }
    değer=i32(0); boy=u64(4);
    eğer __t_sysctlbyname("hw.optional.arm.FEAT_I8MM",&değer,&boy,0,0)==0 && değer!=i32(0) { özellik|=u64(512); }
    dön özellik;
}
]]
  end
end
local required_features=({auto=1,scalar=0,sse2=1,avx=3,avx2=7,avx512=15,avx512bw=31,neon=32})[instruction]
if Y.x64_popcnt then required_features=required_features|256 end
if Y.x64_bmi1 then required_features=required_features|1024 end
if Y.x64_bmi2 then required_features=required_features|2048 end
runtime_common=runtime_common..'\nişlev komut_kümesi_uygun():i64 { dön (işlemci_özellikleri() & u64('..required_features..')) == u64('..required_features..'); }\n'
if Y.avx_vnni or instruction=='auto' or instruction=='avx512' or instruction=='avx512bw' or (target=='arm64' and instruction=='neon') then runtime_common=runtime_common..'\ngenel __t_cpu_cache:u64=0;\n' end

if Y.sayac then runtime_mac=runtime_mac:gsub('__t_argv=v;dön ana%(%); }','__t_argv=v;r:=ana(); t_sayac_dok(); dön r; }') end
if Y.sayac then runtime_common=runtime_common..'\ngenel __t_sayac:u64[262144];\nişlev t_sayac_dok() { f:=dosya_aç("t_sayac.bin","wb"); eğer f!=0 { dosya_yaz(adres(__t_sayac),2097152,f); dosya_kapat(f); } }\n' end
local tokens={}
do
local function lex(source,file,internal)
local tokens={};local pos,line=1,1;local lines={}
local function at(n)
  if not lines[n] then locations[#locations+1]={file,n};lines[n]=#locations end
  return lines[n]
end
while pos<=#source do
  location=at(line)
  local c=source:sub(pos,pos)
  if c:match('%s') then if c=='\n' then line=line+1 end; pos=pos+1
  elseif source:sub(pos,pos+1)=='/*' then
    local depth=1;pos=pos+2
    while depth>0 do
      if pos>#source then fail('kapanmamış blok yorumu') end
      local pair=source:sub(pos,pos+1)
      if pair=='/*' then depth=depth+1;pos=pos+2
      elseif pair=='*/' then depth=depth-1;pos=pos+2
      else if source:sub(pos,pos)=='\n' then line=line+1 end;pos=pos+1 end
    end
  elseif source:sub(pos,pos+1)=='//' then pos=source:find('\n',pos,true) or (#source+1)
  elseif c=='"' then
    local start=line;local value={};pos=pos+1
    while pos<=#source and source:sub(pos,pos)~='"' do
      local ch=source:sub(pos,pos)
      if ch=='\\' then
        pos=pos+1;ch=source:sub(pos,pos)
        ch=({n='\n',r='\r',t='\t',['\\']='\\',['"']='"'})[ch]
        if not ch then fail('geçersiz metin kaçışı') end
      elseif ch=='\n' then line=line+1 end
      value[#value+1]=ch;pos=pos+1
    end
    if pos>#source then fail('kapanmamış metin') end
    pos=pos+1;tokens[#tokens+1]={'<metin>',at(start),table.concat(value)}
  else
    local s=source:match('^0[xX]%x+',pos) or source:match('^%d+%.%d+[eE][+-]?%d+',pos) or source:match('^%d+%.%d+',pos) or source:match('^%d+[eE][+-]?%d+',pos) or source:match('^%d+',pos) or source:match('^[%a_\128-\255][%w_\128-\255]*',pos)
    if not s then
      local two=source:sub(pos,pos+1)
      s=({['+=']=true,['-=']=true,['*=']=true,['/=']=true,['%=']=true,['&=']=true,['|=']=true,['^=']=true,['::']=true,[':=']=true,['==']=true,['!=']=true,['<=']=true,['>=']=true,['<<']=true,['>>']=true,['&&']=true,['||']=true})[two] and two or c
      if not s:match('^[%w_\128-\255]+$') and not ({['+=']=1,['-=']=1,['*=']=1,['/=']=1,['%=']=1,['&=']=1,['|=']=1,['^=']=1,['::']=1,[':=']=1,['==']=1,['!=']=1,['<=']=1,['>=']=1,['+']=1,['-']=1,['*']=1,['<']=1,['>']=1,['=']=1,['(']=1,[')']=1,['{']=1,['}']=1,[';']=1,[':']=1,[',']=1,['&']=1,['|']=1,['^']=1,['~']=1,['<<']=1,['>>']=1,['&&']=1,['||']=1,['!']=1,['/']=1,['%']=1,['.']=1,['[']=1,[']']=1})[s] then fail('geçersiz karakter '..s) end
    end
    if not internal and s:sub(1,4)=='__t_' then fail('__t_ öneki derleyiciye ayrılmıştır') end
    tokens[#tokens+1]={s,at(line)};pos=pos+#s
  end
end
return tokens,at(line)
end
local function normal(p)
  p=p:gsub('\\','/');local root=p:match('^%a:/') or (p:sub(1,1)=='/' and '/' or '')
  local parts={}
  for part in p:sub(#root+1):gmatch('[^/]+') do
    if part=='..' and #parts>0 and parts[#parts]~='..' then parts[#parts]=nil
    elseif part~='.' and part~='' and (part~='..' or root=='') then parts[#parts+1]=part end
  end
  return root..table.concat(parts,'/')
end
local included,active={},{}
local function include(file,contents,depth)
  file=normal(file)
  if active[file] then fail('döngüsel ekle: '..file) end
  if included[file] then return end
  if depth>64 then fail('ekle derinliği 64 sınırını aştı') end
  if not contents then
    local f,err=io.open(file,'rb');if not f then fail('ekle dosyası açılamadı: '..file..' ('..err..')') end
    contents=f:read('a');f:close()
  end
  included[file]=true;active[file]=true
  local list,last=lex(contents,file,false);local i,nesting=1,0
  while i<=#list do
    local t=list[i];location=t[2]
    if t[1]=='ekle' and list[i+1] and list[i+1][1]=='<metin>' then
      if nesting~=0 then fail('ekle yalnızca dosyanın üst düzeyinde kullanılabilir') end
      local name,ending=list[i+1],list[i+2]
      if not name or name[1]~='<metin>' or not ending or ending[1]~=';' then fail('ekle "dosya.tt"; bekleniyordu') end
      local relative=name[3]:gsub('\\','/')
      if relative=='' or relative:find('%z') then fail('geçersiz ekle yolu') end
      local resolved=(relative:sub(1,1)=='/' or relative:match('^%a:/')) and relative or ((file:match('^(.*[/])') or '')..relative)
      include(resolved,nil,depth+1);i=i+3
    else
      if t[1]=='{' then nesting=nesting+1 elseif t[1]=='}' then nesting=nesting-1 end
      tokens[#tokens+1]=t;i=i+1
    end
  end
  active[file]=nil;location=last
end
include(path,source,1)
runtime_common=runtime_common..'\nsabit T_AVX_VNNI='..(Y.avx_vnni and '1' or '0')..';\n'
local cfg_ins=os.getenv('YB_PGO_INS') or instruction
runtime_common=runtime_common..'\nsabit T_ÖNPAKET_AVX2='..((target=='x86_64' and (cfg_ins=='avx2' or (cfg_ins=='auto' and not Y.avx512_auto))) and '1' or '0')..';\n'
runtime_common=runtime_common..'\nsabit T_GRUP_AVX2='..((target=='x86_64' and cfg_ins=='avx2') and '1' or '0')..';\n'

runtime_common=runtime_common..'\nsabit T_SATIR_AVX='..((target=='x86_64' and (cfg_ins=='avx' or cfg_ins=='auto')) and '1' or '0')..';\n'
local runtime,last=lex(runtime_common..(windows and runtime_windows or runtime_mac),'<T çalışma zamanı>',true)
for _,t in ipairs(runtime) do tokens[#tokens+1]=t end
tokens[#tokens+1]={'<son>',last}
end
local ti=1
local function peek() return tokens[ti] and tokens[ti][1] or '<son>' end
local function take(s)
  local t=tokens[ti]
  if not t then fail('beklenmeyen dosya sonu') end
  location=t[2]
  if s and t[1]~=s then fail(s..' bekleniyordu, bulunan '..t[1]) end
  ti=ti+1;return t[1]
end
local precedence={['||']=-1,['&&']=0,['/']=9,['%']=9,['|']=1,['^']=2,['&']=3,['<<']=7,['>>']=7,['==']=5,['!=']=5,['<']=6,['>']=6,['<=']=6,['>=']=6,['+']=8,['-']=8,['*']=9}
local expr,parse_type
local atom
local function primary()
  if peek()=='<metin>' then local v=tokens[ti][3];take();return {'string',v} end
  if peek()=='(' then take();local e=expr(-1);take(')');return e end
  if peek()=='-' then take();if peek()=='9223372036854775808' then take();return {'num',math.mininteger} end;return {'neg',atom()} end
  if peek()=='!' then take();return {'==',atom(),{'num',0}} end
  if peek()=='&' then take();return {'ref',atom()} end
  if peek()=='~' then take();return {'bitnot',atom()} end
  local t=take()
  if t:match('^%d') and not t:match('^0[xX]') and (t:find('.',1,true) or t:find('[eE]')) then return {'real',assert(tonumber(t))} end
  if t:match('^%d+$') or t:match('^0[xX]%x+$') then
    if t:match('^0[xX]') and #t>18 then fail('64 bit hex sabiti taşması') end
    local n=tonumber(t);if not math.type(n) or math.type(n)~='integer' then fail('i64 sabiti taşması: '..t) end
    return {'num',n}
  end
  if not t:match('^[%a_\128-\255][%w_\128-\255]*$') then fail('ifade bekleniyordu: '..t) end
  local types
  if peek()=='::' then
    take();take('[');types={parse_type()}
    while peek()==',' do take();types[#types+1]=parse_type() end
    take(']')
  end
  if peek()=='(' then
    take();local args={}
    if peek()~=')' then repeat args[#args+1]=expr(-1);if peek()~=',' then break end;take(',') until false end
    take(')');return {'call',t,args,typeargs=types}
  end
  if types then return {'generic',t,types} end
  return {'var',t}
end
atom=function()
  local at=tokens[ti][2];local value=primary()
  while peek()=='.' or peek()=='[' do
    if peek()=='.' then take();value={'field',value,take()}
    else take();local i=expr(-1);take(']');value={'index',value,i} end
  end
  value.line=at;return value
end
parse_type=function()
  local t=take()
  if peek()=='[' then take();take(']');t=t..'[]' end
  return t
end
expr=function(min,a)
  a=a or atom()
  while precedence[peek()] and precedence[peek()]>=min do
    local op=take();a={op,a,expr(precedence[op]+1),line=a.line}
  end
  return a
end
local block,statement
local function assignment(terminator,lhs)
  lhs=lhs or atom();local n
  if peek()==terminator then n={'eval',lhs}
  else
    local annotation;if peek()==':' then take();annotation=parse_type() end
    local op=take();local compound=op:match('^([+%-%*/%%&|^])=$')
    if compound then
      if annotation then fail('bileşik atamada tür belirtilmez') end
      n={'update',lhs,expr(-1),compound}
    elseif op==':=' or op=='=' then
      if lhs[1]=='var' then n={op,lhs[2],expr(-1),annotation}
      else
        if op~='=' or annotation or (lhs[1]~='field' and lhs[1]~='index') then fail('alan/dizi ataması = ister') end
        n={'store',lhs,expr(-1)}
      end
    else fail('atama bekleniyordu') end
  end
  if terminator==';' then take(';') end
  return n
end
statement=function()
  local at=tokens[ti][2];local k=peek();local n
  if k=='{' then return {'scope',block()} end
  take()
  if k=='kır' or k=='sürdür' then n={k};take(';')
  elseif k=='dön' then n={'return',expr(-1)};take(';')
  elseif k=='ertele' then n={'defer',block()}
  elseif k=='eğer' then
    n={'if',expr(-1),block()}
    if peek()=='yoksa' then take();n[4]=peek()=='eğer' and {statement()} or block() end
  elseif k=='iken' then n={'while',expr(-1),block()}
  elseif k=='yinele' or k=='için' then
    take('(');local init=assignment(';');local condition=expr(-1);take(';');local step=assignment(')');take(')')
    n={'scope',{init,{'while',condition,block(),step={step}}}}
  else
    ti=ti-1;local lhs=atom();local pk=peek()
    if pk=='iken' or precedence[pk] then
      local cond=expr(-1,lhs);take('iken');n={'while',cond,block()}
    else n=assignment(';',lhs) end
  end
  n.line=at;return n
end
block=function()
  take('{');local b={}
  while peek()~='}' do b[#b+1]=statement() end
  take('}');return b
end
local functions={};local signatures={};local structures={};local constants={};local globals={};local global_order={};local callbacks={};local templates={}
while peek()~='<son>' do
  local declaration_at=tokens[ti][2]
  if peek()=='imza' then
    take();local n=take();if callbacks[n] then fail('yinelenen imza: '..n) end
    take('(');local args={}
    if peek()~=')' then repeat args[#args+1]=parse_type();if peek()~=',' then break end;take() until false end
    take(')');take(':');local result=parse_type();take(';')
    callbacks[n]={args=args,result=result,line=declaration_at}
  elseif peek()=='genel' or peek()=='tablo' then
    local readonly=take()=='tablo';local n=take();take(':');local t=take();local count
    if peek()=='[' then take();if peek()~=']' then count=expr(-1) else t=t..'[]' end;take(']') end
    if globals[n] then fail('yinelenen genel: '..n) end
    local init
    if peek()=='=' then
      take()
      if peek()=='{' then
        take();init={}
        if peek()~='}' then repeat init[#init+1]=expr(-1);if peek()~=',' then break end;take();if peek()=='}' then break end until false end
        take('}')
      else init=expr(-1) end
    end
    take(';');globals[n]={name=n,element=t,count=count,init=init,readonly=readonly,line=declaration_at};global_order[#global_order+1]=globals[n]
  elseif peek()=='sabit' then
    take();local n=take();if constants[n] then fail('yinelenen sabit: '..n) end
    local annotation;if peek()==':' then take();annotation=parse_type() end
    take('=');constants[n]={expr=expr(-1),annotation=annotation,line=declaration_at};take(';')
  elseif peek()=='yapı' then
    take();local n=take();if structures[n] then fail('yinelenen yapı: '..n) end
    take('{');local fields={}
    while peek()~='}' do
      local field=take();take(':');local t=take();local count
      if peek()=='[' then
        take();if peek()==']' then take();t=t..'[]'
        else count=expr(-1);take(']') end
      end
      take(';');fields[#fields+1]={field,t,count}
    end
    take('}');structures[n]={raw=fields,line=declaration_at}
  else
  take('işlev');local n=take();local generics
  if peek()=='[' then
    take();generics={take()};while peek()==',' do take();generics[#generics+1]=take() end;take(']')
    local seen={};for _,t in ipairs(generics) do
      if not t:match('^[%a_\128-\255][%w_\128-\255]*$') or seen[t] then fail('geçersiz/yinelenen şablon türü: '..t) end;seen[t]=true
    end
    if n=='ana' then fail('ana şablon olamaz') end
  end
  take('(');local params={};local types={}
  if peek()~=')' then repeat
    local v=take();if not v:match('^[%a_\128-\255][%w_\128-\255]*$') then fail('parametre adı bekleniyordu') end
    params[#params+1]=v;types[#params]='i64'
    if peek()==':' then take();types[#params]=parse_type() end
    if peek()~=',' then break end;take(',')
  until false end
  take(')');local result='i64';if peek()==':' then take();result=parse_type() end
  if signatures[n] then fail('yinelenen işlev: '..n) end
  if #params>32 then fail('en fazla 32 parametre desteklenir') end
  signatures[n]=#params;local fn={n,params,block(),types,result,line=declaration_at}
  if generics then fn.generics=generics;templates[n]=fn else functions[#functions+1]=fn end
  end
end
if signatures.ana~=0 then fail('parametresiz ana işlevi gerekli') end

local numeric={i8={8,true},u8={8,false},i16={16,true},u16={16,false},i32={32,true},u32={32,false},i64={64,true},u64={64,false}}
numeric.f32={32,true,float=true};numeric.f64={64,true,float=true}
local valid_type={adres=true,dosya=true,['işçi']=true}
for k in pairs(numeric) do valid_type[k]=true end
local pointer_type={adres=true};local infer,constant_eval,resolve_constant
for n in pairs(callbacks) do if valid_type[n] or structures[n] or signatures[n] then fail('imza adı çakışması: '..n) end;valid_type[n]=true end
for n in pairs(numeric) do valid_type[n..'[]']=true;pointer_type[n..'[]']=true end
for n in pairs(structures) do
  if valid_type[n] or signatures[n] then fail('yapı adı çakışması: '..n) end
  valid_type[n]=true;pointer_type[n]=true
  valid_type[n..'[]']=true;pointer_type[n..'[]']=true
end
local function clone(n)
  if type(n)~='table' then return n end
  local r={};for k,v in pairs(n) do r[k]=clone(v) end;return r
end

local instances={};local instance_count=0
local type_arguments={boyut=true,yerel=true,yeni=true,yerel_dizi=true,yeni_dizi=true,['gör']=true,['dizi_gör']=true,['bit_gör']=true}
local function specialize(name,args)
  local template=templates[name]
  if not template then fail('şablon işlev bulunamadı: '..name) end
  if #args~=#template.generics then fail('şablon tür sayısı uyuşmuyor: '..name) end
  for _,t in ipairs(args) do if not valid_type[t] then fail('bilinmeyen şablon türü: '..t) end end
  local key=name..'['..table.concat(args,',')..']'
  if instances[key] then return instances[key] end
  instance_count=instance_count+1;if instance_count>1024 then fail('1024 şablon özelleştirmesi sınırı aşıldı') end
  local map={};for i,t in ipairs(template.generics) do map[t]=args[i] end
  local function replace(t)
    if map[t] then return map[t] end
    local base=t:match('^(.-)%[%]$');return base and map[base] and map[base]..'[]' or t
  end
  local function substitute(n)
    if type(n)~='table' then return end
    if n[1]==':=' and n[4] then n[4]=replace(n[4]) end
    if n[1]=='call' then
      if type_arguments[n[2]] and n[3][1] and n[3][1][1]=='var' then n[3][1][2]=replace(n[3][1][2]) end
      n[2]=replace(n[2])
    end
    local types=n.typeargs or (n[1]=='generic' and n[3])
    if types then for i,t in ipairs(types) do types[i]=replace(t) end end
    for _,v in ipairs(n) do if type(v)=='table' then substitute(v) end end
    if n.step then substitute(n.step) end
  end
  local fn=clone(template);fn[1]='__t_örnek_'..instance_count;fn.generics=nil;fn.specialization=key
  for i,t in ipairs(fn[4]) do fn[4][i]=replace(t) end;fn[5]=replace(fn[5]);substitute(fn[3])
  instances[key]=fn[1];functions[#functions+1]=fn;signatures[fn[1]]=#fn[2];return fn[1]
end
local function expand_templates(n)
  if type(n)~='table' then return end
  location=n.line or location
  if n[1]=='call' and n.typeargs then n[2]=specialize(n[2],n.typeargs);n.typeargs=nil
  elseif n[1]=='generic' then n[2]=specialize(n[2],n[3]);n[1]='var';n[3]=nil
  elseif n[1]=='call' and templates[n[2]] then fail('şablon çağrısı açık tür ister: '..n[2]..'::[Tür](...)') end
  for _,v in ipairs(n) do if type(v)=='table' then expand_templates(v) end end
  if n.step then expand_templates(n.step) end
end
for name,fn in pairs(templates) do
  location=fn.line or location
  for _,t in ipairs(fn.generics) do if valid_type[t] or signatures[t] then fail('şablon tür adı çakışması: '..t) end end
  if valid_type[name] then fail('şablon adı çakışması: '..name) end
end
local function layout_structure(name)
  local st=structures[name];location=st.line or location;if st.size then return st.size end
  if st.busy then fail('döngüsel yapı boyutu: '..name) end;st.busy=true
  local offset,alignment=0,1;st.fields={}
  for _,field in ipairs(st.raw) do
    local n,t,count=field[1],field[2],field[3]
    if count then infer(count,'i64');count=constant_eval(count);if count<1 or count>1048576 then fail('alan dizisi 1..1048576 öğe ister') end end
    if st.fields[n] then fail('yinelenen alan: '..n) end
    if not valid_type[t] then fail('bilinmeyen alan türü: '..t) end
    if count and not numeric[t] then fail('sabit alan dizisi sayısal tür ister') end
    local size=numeric[t] and numeric[t][1]//8 or 8
    offset=(offset+size-1)//size*size;alignment=math.max(alignment,size)
    st.fields[n]={offset=offset,type=count and t..'[]' or t,array=count~=nil,boy=size*(count or 1)}
    offset=offset+size*(count or 1)
  end
  st.size=(offset+alignment-1)//alignment*alignment;st.busy=nil
  if st.size==0 then fail('boş yapı desteklenmiyor: '..name) end
  return st.size
end
for _,g in ipairs(global_order) do
  location=g.line or location
  if valid_type[g.name] or signatures[g.name] or constants[g.name] then fail('genel adı çakışması: '..g.name) end
  if not valid_type[g.element] or (g.count and not numeric[g.element] and not structures[g.element]) then fail('geçersiz genel türü: '..g.element) end
  g.type=g.count and g.element..'[]' or g.element
  g.direct=g.count~=nil or structures[g.element]~=nil
end
local externs,builtins={},{}
local function builtin(n,args,result,mac,win,abi)
  externs[#externs+1]=windows and (win or mac) or mac
  builtins[n]={#externs,#args,args,result,abi or 'word'}
end
local math_symbols={log=true,exp=true,pow=true,floor=true,ceil=true}
for _,d in ipairs({{'logaritma','log',1},{'üstel','exp',1},{'üs','pow',2},{'aşağı_yuvarla','floor',1},{'yukarı_yuvarla','ceil',1}}) do
  local args={'f64'};if d[3]==2 then args[2]='f64' end;builtin(d[1],args,'f64',d[2],nil,'float64')
end
builtin('karakter_oku',{},'i64','getchar',nil,'int')
builtin('karakter_yaz',{'i64'},'i64','putchar',nil,'int')
builtin('satır_yaz',{'adres'},'i64','puts',nil,'int')
builtin('çıktıyı_boşalt',{'adres'},'i64','fflush',nil,'int')
builtin('dosya_boşalt',{'dosya'},'i64','fflush',nil,'int')
builtin('__t_dup',{'i64'},'i64','dup','_dup','int')
builtin('__t_fdopen',{'i64','adres'},'dosya','fdopen','_fdopen')
builtin('__t_close',{'i64'},'i64','close','_close','int')
builtin('bellek_ayır',{'i64'},'adres','malloc')
builtin('bellek_yenile',{'adres','i64'},'adres','realloc')
builtin('bellek_bırak',{'adres'},'i64','free',nil,'void')
builtin('dosya_aç',{'adres','adres'},'dosya','fopen')
builtin('__t_fread',{'adres','i64','i64','dosya'},'i64','fread')
builtin('__t_fwrite',{'adres','i64','i64','dosya'},'i64','fwrite')
builtin('dosya_kapat',{'dosya'},'i64','fclose',nil,'int')
builtin('dosya_konumla',{'dosya','i64','i64'},'i64','fseeko','_fseeki64','int')

if windows then builtin('__t_fgetpos',{'dosya','adres'},'i64','fgetpos',nil,'int')
else builtin('dosya_konumu',{'dosya'},'i64','ftello') end
builtin('dosya_hata',{'dosya'},'i64','ferror',nil,'int')
builtin('dosya_sonu',{'dosya'},'i64','feof',nil,'int')
local kernel32={WaitForSingleObject=true,CloseHandle=true,Sleep=true,QueryPerformanceCounter=true,QueryPerformanceFrequency=true,GetActiveProcessorCount=true,CreateFileMappingA=true,MapViewOfFile=true,UnmapViewOfFile=true}
if windows then
  local defs={
    {'__t_srw_init','InitializeSRWLock'},{'__t_srw_lock','AcquireSRWLockExclusive'},{'__t_srw_unlock','ReleaseSRWLockExclusive'},
    {'__t_cv_init','InitializeConditionVariable'},{'__t_cv_wake','WakeConditionVariable'},{'__t_cv_wake_all','WakeAllConditionVariable'},
  }
  for _,d in ipairs(defs) do builtin(d[1],{'adres'},'i64',d[2],nil,'void');kernel32[d[2]]=true end
  builtin('__t_cv_wait',{'adres','adres','i64','i64'},'i64','SleepConditionVariableSRW',nil,'int');kernel32.SleepConditionVariableSRW=true
else
  for _,d in ipairs({{'mutex_init',2},{'mutex_lock',1},{'mutex_unlock',1},{'mutex_destroy',1},{'cond_init',2},{'cond_wait',2},{'cond_signal',1},{'cond_broadcast',1},{'cond_destroy',1}}) do
    local args=d[2]==2 and {'adres','adres'} or {'adres'}
    builtin('__t_'..d[1],args,'i64','pthread_'..d[1],nil,'int')
  end
end
builtin('__t_fileno',{'dosya'},'i64','fileno','_fileno','int')
if windows then
  builtin('__t_oshandle',{'i64'},'i64','_get_osfhandle')
  builtin('__t_create_mapping',{'i64','adres','i64','i64','i64','adres'},'i64','CreateFileMappingA')
  builtin('__t_map_view',{'i64','i64','i64','i64','i64'},'adres','MapViewOfFile')
  builtin('__t_unmap_view',{'adres'},'i64','UnmapViewOfFile',nil,'int')
else
  builtin('__t_mmap',{'adres','i64','i64','i64','i64','i64'},'adres','mmap')
  builtin('__t_munmap',{'adres','i64'},'i64','munmap',nil,'int')
end
builtin('bellek_kopyala',{'adres','adres','i64'},'adres','memcpy')
builtin('bellek_taşı',{'adres','adres','i64'},'adres','memmove')
builtin('bellek_karşılaştır',{'adres','adres','i64'},'i64','memcmp',nil,'int')
builtin('__t_memset',{'adres','i64','i64'},'adres','memset')
builtin('metin_uzunluğu',{'adres'},'i64','strlen')
builtin('__t_strcmp',{'adres','adres'},'i64','strcmp',nil,'int')
builtin('__t_strncmp',{'adres','adres','i64'},'i64','strncmp',nil,'int')
builtin('metin_tamsayı',{'adres','adres','i64'},'i64','strtoll','_strtoi64')
if windows then
  builtin('__t_errno',{},'adres','_errno')
  builtin('__t_aligned_malloc',{'i64','i64'},'adres','_aligned_malloc')
  builtin('__t_aligned_free',{'adres'},'i64','_aligned_free',nil,'void')
  builtin('__t_sleep',{'i64'},'i64','Sleep',nil,'void')
  builtin('__t_qpc',{'adres'},'i64','QueryPerformanceCounter',nil,'int')
  builtin('__t_qpf',{'adres'},'i64','QueryPerformanceFrequency',nil,'int')
  builtin('__t_cpu_count',{'i64'},'i64','GetActiveProcessorCount',nil,'int')
else
  builtin('__t_posix_memalign',{'adres','i64','i64'},'i64','posix_memalign',nil,'int')
  builtin('__t_clock_gettime',{'i64','adres'},'i64','clock_gettime',nil,'int')
  builtin('__t_nanosleep',{'adres','adres'},'i64','nanosleep',nil,'int')
  builtin('__t_errno',{},'adres',platform=='android' and '__errno' or (linux and '__errno_location' or '__error'))
  if linux then builtin('__t_get_nprocs',{},'i64','get_nprocs',nil,'int')
  else builtin('__t_sysctlbyname',{'adres','adres','adres','adres','i64'},'i64','sysctlbyname',nil,'int') end
end
if windows then
  builtin('__t_beginthreadex',{'adres','i64','işçi','adres','i64','adres'},'i64','_beginthreadex')
  builtin('__t_wait',{'i64','i64'},'u32','WaitForSingleObject')
  builtin('__t_close',{'i64'},'i64','CloseHandle',nil,'int')
  builtin('__t_exit',{'i64'},'i64','exit',nil,'void')
else
  builtin('__t_pthread_create',{'adres','adres','işçi','adres'},'i64','pthread_create',nil,'int')
  builtin('__t_pthread_join',{'i64','adres'},'i64','pthread_join',nil,'int')
end
if windows then
  builtin('__t_wfopen',{'adres','adres'},'dosya','_wfopen')
  builtin('__t_wgetmainargs',{'adres','adres','adres','i64','adres'},'i64','__wgetmainargs',nil,'int')
  for _,d in ipairs({
    {'__t_utf8_wide','MultiByteToWideChar',{'i64','i64','adres','i64','adres','i64'},'i64','int'},
    {'__t_wide_utf8','WideCharToMultiByte',{'i64','i64','adres','i64','adres','i64','adres','adres'},'i64','int'},
    {'__t_affinity','SetThreadGroupAffinity',{'i64','adres','adres'},'i64','int'},
    {'__t_get_affinity','GetThreadGroupAffinity',{'i64','adres'},'i64','int'},
    {'__t_virtual_alloc','VirtualAlloc',{'adres','i64','i64','i64'},'adres'},
    {'__t_virtual_free','VirtualFree',{'adres','i64','i64'},'i64','int'},
    {'__t_numa_alloc','VirtualAllocExNuma',{'i64','adres','i64','i64','i64','i64'},'adres'},
    {'__t_large_min','GetLargePageMinimum',{},'i64'}, {'__t_last_error','GetLastError',{},'u32'},
  }) do builtin(d[1],d[3],d[4],d[2],nil,d[5]);kernel32[d[2]]=true end
else
  builtin('__t_attr_init',{'adres'},'i64','pthread_attr_init',nil,'int')
  builtin('__t_attr_destroy',{'adres'},'i64','pthread_attr_destroy',nil,'int')
  builtin('__t_attr_stack',{'adres','i64'},'i64','pthread_attr_setstacksize',nil,'int')
  if linux then
    builtin('__t_set_affinity',{'i64','i64','adres'},'i64','sched_setaffinity',nil,'int')
    builtin('__t_get_affinity',{'i64','i64','adres'},'i64','sched_getaffinity',nil,'int')
    builtin('__t_syscall',{'i64','adres','i64','i64','adres','i64','i64'},'i64','syscall')
  end
end
if platform=='android' then builtin('__t_libc_init',{'adres','adres','adres','adres'},'i64','__libc_init')
elseif linux then builtin('__t_libc_start',{},'i64','__libc_start_main') end
if linux and target=='arm64' then builtin('__t_getauxval',{'u64'},'u64','getauxval') end
local primitives={
 ['seyrek_karma_indis_u8_i8_i32']={{'adres','adres','adres','adres','i64','i64','adres','i64'},'i64'},
 ['seyrek_çift_indis_u8_i16_i32']={{'adres','adres','adres','adres','i64','i64','adres','i64'},'i64'},
 ['yoğun_çift_u8_i16_i32']={{'adres','adres','adres','adres','i64','i64'},'i64'},
 ['satır_topla_çıkar_i16']={{'adres','adres','i64','adres','i64','adres','i64'},'i64'},
 ['satır_topla_çıkar_i8_i16']={{'adres','adres','i64','adres','i64','adres','i64'},'i64'},
 ['satır_topla_çıkar_karma']={{'adres','adres','i64','adres','adres','adres'},'i64'},
 ['satır_çarp_kırp_indis4_i8_i16_u8']={{'adres','adres','i64','adres','adres','i64','adres','i64'},'i64'},
 ['indis4_u8']={{'adres','i64','adres','adres'},'i64'},
 ['çarp_kırp_indis4_i16_u8']={{'adres','adres','adres','i64','adres','adres','i64'},'i64'},
 ['çarp_kırp_i16_u8']={{'adres','adres','adres','i64'},'i64'},
 ['kırp_çift_i32_u8']={{'adres','adres','i64','i64'},'i64'},
 ['kırp_i32_u8']={{'adres','adres','i64','i64','i64'},'i64'},
 ['kare_kırp_i16_u8']={{'adres','adres','i64','i64','i64'},'i64'},
 ['nokta_u8_i8']={{'adres','adres','i64'},'i64'},
 ['katla_u8_i8_i32']={{'adres','adres','i64','i64'},'i64'},
 ['işlemci_özellikleri']={{},'u64'},
 ['kırp_i16_u8']={{'adres','adres','i64','i64'},'i64'},['çarp_yüksek_u64']={{'u64','u64'},'u64'},
 ['vektör_topla_i16']={{'adres','adres','adres','i64'},'i64'},['vektör_çıkar_i16']={{'adres','adres','adres','i64'},'i64'},
 adres_bitleri={{'adres'},'u64'},['işlemci_bekle']={{},'i64'},['öngetir']={{'adres'},'i64'},son_bit={{'u64'},'i64'},bayt_ters={{'u64'},'u64'},bit_ters={{'u64'},'u64'},

 dizi={{'i64'},'adres'},bayt_oku={{'adres','i64'},'i64'},bayt_yaz={{'adres','i64','i64'},'i64'},
 ['sayı_oku']={{'adres','i64'},'i64'},['sayı_yaz']={{'adres','i64','i64'},'i64'},
 bit_say={{'i64'},'i64'},ilk_bit={{'i64'},'i64'},nokta8_i16={{'adres','adres'},'i64'},
 ['adres_ekle']={{'adres','i64'},'adres'},
 ['vektör_topla_i32']={{'adres','adres','adres','i64'},'i64'},
 ['vektör_topla_i8_i16']={{'adres','adres','adres','i64'},'i64'},
 ['vektör_çıkar_i8_i16']={{'adres','adres','adres','i64'},'i64'},
 ['seyrek_blok_indis_u8_i8_i32']={{'adres','adres','adres','adres','i64','i64','adres','i64'},'i64'},
 ['seyrek_blok_u8_i8_i32']={{'adres','adres','adres','adres','i64','i64'},'i64'},
 ['yoğun_blok_u8_i8_i32']={{'adres','adres','adres','adres','i64','i64'},'i64'},
 ['karışım_i32']={{'adres','adres','i64','i64','adres','i64'},'i64'},
 ['vektör_topla_çıkar_i16']={{'adres','adres','adres','adres','i64'},'i64'},['vektör_topla_çıkar_i32']={{'adres','adres','adres','adres','i64'},'i64'},
 ['vektör_enbüyük_i16']={{'adres','adres','adres','i64'},'i64'},['vektör_topla_i16_i32']={{'adres','adres','adres','i64'},'i64'},
 ['yoğun_i16']={{'adres','adres','adres','i64','i64'},'i64'},['ekle_relu512_i32_i16']={{'adres','adres','adres','i64'},'i64'},['havuz_i16']={{'adres','adres','adres','i64'},'i64'},['taş_havuz_i16']={{'adres','i64','adres','adres'},'i64'},['taşlar_havuz_i16']={{'adres','adres','i64','adres','adres'},'i64'},
 atomik_oku={{'adres'},'i64'},atomik_yaz={{'adres','i64'},'i64'},atomik_ekle={{'adres','i64'},'i64'},
 ['atomik_kıyas_değiştir']={{'adres','i64','i64'},'i64'},
}
primitives.adres_oku={{'adres','i64'},'adres'}
primitives.adres_yaz={{'adres','i64','adres'},'adres'}
for n in pairs(numeric) do
  primitives[n..'_oku']={{'adres','i64'},n}
  primitives[n..'_yaz']={{'adres','i64',n},n}
end
local declarations={}
local function check_function_name(n)
  if builtins[n] or primitives[n] or valid_type[n] or ({['seç']=true,['karekök']=true,['bit_gör']=true,['çağır']=true,['işlev_adresi']=true,yerel=true,yeni=true,["gör"]=true,["dizi_gör"]=true,yerel_dizi=true,yeni_dizi=true,boyut=true,adres=true,sil=true})[n] then fail('ayrılmış ilkel adı: '..n) end
end
for n,fn in pairs(templates) do location=fn.line or location;check_function_name(n) end
for _,c in pairs(constants) do expand_templates(c.expr) end
for _,g in ipairs(global_order) do expand_templates(g.init);expand_templates(g.count) end
for _,st in pairs(structures) do for _,f in ipairs(st.raw) do expand_templates(f[3]) end end
for _,fn in ipairs(functions) do expand_templates(fn[3]) end

for _,fn in ipairs(functions) do
  location=fn.line or location;check_function_name(fn[1])
  declarations[fn[1]]=fn
  if not valid_type[fn[5]] then fail('bilinmeyen dönüş türü: '..fn[5]) end
  for _,t in ipairs(fn[4]) do if not valid_type[t] then fail('bilinmeyen parametre türü: '..t) end end
end
if declarations.ana[5]~='i64' then fail('ana dönüş türü i64 olmalı') end
local type_scopes={}
local function variable_type(n)
  for i=#type_scopes,1,-1 do if type_scopes[i][n] then return type_scopes[i][n] end end
  if constants[n] then local c=resolve_constant(n);return c.type,c.value end
  if globals[n] then return globals[n].type,nil,globals[n] end
  fail('tanımsız değişken: '..n)
end
local function type_error(expected,actual) fail('tür uyuşmazlığı: '..expected..' bekleniyordu, bulunan '..actual) end
infer=function(e,expected)
  location=e.line or location
  local op=e[1];local t
  if op=='num' then
    t='i64'
    if expected and numeric[expected] then
      local spec=numeric[expected]
      if spec[1]<64 and not spec.float then
        local hi=(1<<(spec[1]-(spec[2] and 1 or 0)))-1
        local lo=spec[2] and -(1<<(spec[1]-1)) or 0
        if e[2]>hi or e[2]<lo then fail('sabit hedef türe sığmıyor: '..expected) end
      end
      t=expected
    elseif expected and e[2]==0 then t=expected end
  elseif op=='ref' then
    local lhs=e[2];infer(lhs)
    if (lhs[1]~='var' and lhs[1]~='field' and lhs[1]~='index') or lhs.constant~=nil then fail('& saklama alanı olan bir değer ister') end
    t='adres'
  elseif op=='real' then
    t=expected and numeric[expected] and numeric[expected].float and expected or 'f64'
  elseif op=='neg' or op=='bitnot' then
    if op=='neg' and e[2][1]=='num' and expected and numeric[expected] then t=infer({'num',-e[2][2]},expected);e[2].type=t
    else t=infer(e[2],expected) end
    if not numeric[t] or (op=='bitnot' and numeric[t].float) then fail('geçersiz tekli sayısal işlem') end
  elseif op=='string' then t='adres'
  elseif op=='var' then t,e.constant,e.global=variable_type(e[2])
  elseif op=='field' then
    local base=infer(e[2]);local st=structures[base];if st then layout_structure(base) end
    if not st or not st.fields[e[3]] then fail('bilinmeyen yapı alanı: '..base..'.'..e[3]) end
    e.field=st.fields[e[3]];t=e.field.type
  elseif op=='index' then
    local base=infer(e[2]);local element=base:match('^(.-)%[%]$')
    if not element or (not numeric[element] and not structures[element]) then fail('indeksleme türlenmiş dizi ister') end
    infer(e[3],'i64');e.element=element;t=element
  elseif op=='call' then
    local n=e[2]
    if n=='seç' then
      if #e[3]~=3 then fail('seç koşul ve iki değer ister') end
      local ct=infer(e[3][1]);if not numeric[ct] or numeric[ct].float then fail('seç koşulu tamsayı/karşılaştırma olmalı') end
      local a,b=e[3][2],e[3][3]
      if not expected and (a[1]=='num' or a[1]=='real') and b[1]~='num' and b[1]~='real' then t=infer(b);infer(a,t)
      else t=infer(a,expected);infer(b,t) end
    elseif n=='dizi' then
      if #e[3]~=1 then fail('dizi sabit bayt boyutu ister') end
      infer(e[3][1],'i64');local ok,v=pcall(constant_eval,e[3][1]);if not ok or v<1 or v>16777216 then fail('dizi 1..16777216 sabit bayt boyutu ister') end
      e.count=v;t='adres'
    elseif n=='bit_gör' then
      if #e[3]~=2 or e[3][1][1]~='var' then fail('bit_gör hedef tür ve değer ister') end
      t=e[3][1][2];local from=infer(e[3][2]);if not numeric[t] or not numeric[from] or numeric[t][1]~=numeric[from][1] then fail('bit_gör eşit genişlikte sayısal türler ister') end
    elseif n=='karekök' then
      if #e[3]~=1 then fail('karekök tek sayı ister') end;t=infer(e[3][1]);if not numeric[t] or not numeric[t].float then fail('karekök f32/f64 ister') end
    elseif n=='dizi_gör' then
      if #e[3]~=2 or e[3][1][1]~='var' or (not structures[e[3][1][2]] and not numeric[e[3][1][2]]) then fail('dizi_gör eleman türü ve adres ister') end
      infer(e[3][2],'adres');t=e[3][1][2]..'[]'
    elseif n=='gör' then
      if #e[3]~=2 or e[3][1][1]~='var' or not structures[e[3][1][2]] then fail('gör yapı türü ve adres ister') end
      infer(e[3][2],'adres');t=e[3][1][2]
    elseif n=='yerel' or n=='yeni' or n=='boyut' then
      if #e[3]~=1 or e[3][1][1]~='var' then fail(n..' tür adı ister') end
      local name=e[3][1][2];local size=structures[name] and layout_structure(name) or (numeric[name] and numeric[name][1]//8) or (pointer_type[name] and 8)
      if not size or (n~='boyut' and not structures[name]) then fail('bilinmeyen yapı/tür: '..name) end
      e.size=size;t=n=='boyut' and 'i64' or name
    elseif n=='yerel_dizi' or n=='yeni_dizi' then
      if #e[3]~=2 or e[3][1][1]~='var' or (not numeric[e[3][1][2]] and not structures[e[3][1][2]]) then fail(n..' eleman türü ve uzunluk ister') end
      local name=e[3][1][2];e.size=structures[name] and layout_structure(name) or numeric[name][1]//8;infer(e[3][2],'i64');t=name..'[]'
      if n=='yerel_dizi' then
        local ok,v=pcall(constant_eval,e[3][2]);if not ok or v<1 or v>16777216//e.size then fail('yerel_dizi pozitif sabit uzunluk ve en fazla 16777216 bayt ister') end;e.count=v
      end
    elseif n=='adres' or n=='sil' then
      if #e[3]~=1 or not pointer_type[infer(e[3][1])] then fail(n..' veri adresi ister') end
      t=n=='adres' and 'adres' or 'i64'
    elseif n=='çağır' then
      if #e[3]<1 then fail('çağır işlev işaretçisi ister') end
      local cb=callbacks[infer(e[3][1])]
      if not cb then fail('çağır adlandırılmış imza türü ister') end
      if #e[3]~=#cb.args+1 then fail('dolaylı çağrı parametre sayısı uyuşmuyor') end
      for i,a in ipairs(cb.args) do infer(e[3][i+1],a) end
      e.callback=cb;t=cb.result
    elseif n=='işlev_adresi' then
      if #e[3]~=1 or e[3][1][1]~='var' then fail('işlev_adresi işlev adı ister') end
      local fn=declarations[e[3][1][2]]
      if expected and callbacks[expected] then
        local cb=callbacks[expected]
        if not fn or #fn[2]~=#cb.args or fn[5]~=cb.result then fail('işlev adresi imzası uyuşmuyor') end
        for i,a in ipairs(cb.args) do if fn[4][i]~=a then fail('işlev adresi parametre türü uyuşmuyor') end end
        t=expected
      else
        if not fn or #fn[2]~=1 or fn[4][1]~='adres' or fn[5]~='i64' then fail('işlev_adresi için imza türü belirtin; işçi imzası (adres):i64 olmalı') end
        t='işçi'
      end
    elseif numeric[n] then
      if #e[3]~=1 or not numeric[infer(e[3][1])] then fail('sayısal dönüşüm sayısal değer ister') end
      t=n
    else
      local p,b,fn=primitives[n],builtins[n],declarations[n]
      if not p and not b and not fn then fail('tanımsız işlev: '..n) end
      local args=p and p[1] or (b and b[3] or fn[4])
      t=p and p[2] or (b and b[4] or fn[5])
      if #args~=#e[3] then fail('parametre sayısı uyuşmuyor: '..n) end
      for i,a in ipairs(e[3]) do
        local wanted=args[i]

        if (n=='bit_say' or n=='ilk_bit') then
          local actual=infer(a);if actual~='i64' and actual~='u64' then type_error('i64/u64',actual) end
        else infer(a,wanted) end
      end
    end
  elseif op=='&&' or op=='||' then
    if (numeric[infer(e[2])] or {}).float or (numeric[infer(e[3])] or {}).float then fail('mantıksal koşul için float karşılaştırması kullanın') end
    if not numeric[infer(e[2])] or not numeric[infer(e[3])] then fail('mantıksal işlem sayısal koşul ister') end
    t='i64'
  else
    local left,right
    if (e[2][1]=='num' or e[2][1]=='real') and e[3][1]~='num' and e[3][1]~='real' then right=infer(e[3]);left=infer(e[2],right)
    else left=infer(e[2]);right=infer(e[3],left) end
    if left~=right then type_error(left,right) end
    local comparison=op=='==' or op=='!=' or op=='<' or op=='>' or op=='<=' or op=='>='
    if not numeric[left] and not (op=='==' or op=='!=') then fail('adresler üzerinde yalnızca ==/!=; adres aritmetiği için adres_ekle') end
    if numeric[left] and numeric[left].float and not comparison and op~='+' and op~='-' and op~='*' and op~='/' then fail('float için geçersiz işlem: '..op) end
    e.operand=left;t=comparison and 'i64' or left
  end
  if expected and t~=expected then type_error(expected,t) end
  e.type=t;return t
end
local function unsigned_less(a,b) return (a~math.mininteger)<(b~math.mininteger) end
local function unsigned_div(a,b)
  local q,r=0,0
  for i=63,0,-1 do
    local carry=r<0;r=(r<<1)|((a>>i)&1)
    if carry or not unsigned_less(r,b) then r=r-b;q=q|(1<<i) end
  end
  return q,r
end
local function integer_f32(v,unsigned)
  local sign=0;if v<0 and not unsigned then sign=0x80000000;v=-v end
  if v==0 then return 0.0 end
  local high=63;while ((v>>high)&1)==0 do high=high-1 end
  local q
  if high<=23 then q=v<<(23-high)
  else
    local shift=high-23;q=v>>shift;local remainder=v&((1<<shift)-1);local half=1<<(shift-1)
    if remainder>half or (remainder==half and (q&1)~=0) then q=q+1 end
    if q==(1<<24) then high=high+1;q=q>>1 end
  end
  return string.unpack('<f',string.pack('<I4',sign|((high+127)<<23)|(q&0x7fffff)))
end
local function normalize_constant(v,t)
  local n=numeric[t];if n and n.float then
    if t=='f32' and math.type(v)=='integer' then return integer_f32(v,false) end
    return t=='f32' and string.unpack('<f',string.pack('<f',v)) or (v+0.0)
  end
  if not n or n[1]==64 then return v end
  local mask=(1<<n[1])-1;v=v&mask
  if n[2] and v>=(1<<(n[1]-1)) then v=v-(1<<n[1]) end
  return v
end
constant_eval=function(e)
  local k=e[1];local v
  if k=='num' or k=='real' then v=e[2]
  elseif k=='neg' then v=-constant_eval(e[2])
  elseif k=='bitnot' then v=~constant_eval(e[2])
  elseif k=='var' then v=resolve_constant(e[2]).value
  elseif k=='call' and e[2]=='boyut' then v=e.size
  elseif k=='call' and e[2]=='seç' then v=constant_eval(e[3][constant_eval(e[3][1])~=0 and 2 or 3])
  elseif k=='call' and numeric[e[2]] then
    local x=constant_eval(e[3][1])
    if (numeric[e[3][1].type] or {}).float and not numeric[e[2]].float then
      local unsigned=e[2]=='u64';local lower=unsigned and 0.0 or -9223372036854775808.0;local upper=unsigned and 18446744073709551616.0 or 9223372036854775808.0
      if x~=x or x<lower or x>=upper then fail('sabit float dönüşümü aralık dışında') end
      local integer
      if unsigned and x>=9223372036854775808.0 then integer=assert(math.tointeger(math.floor(x-9223372036854775808.0)))|math.mininteger
      else integer=assert(math.tointeger(x<0 and math.ceil(x) or math.floor(x))) end
      return normalize_constant(integer,e[2])
    end
    if e[2]=='f32' and not numeric[e[3][1].type].float then return integer_f32(x,e[3][1].type=='u64') end
    if numeric[e[2]].float and e[3][1].type=='u64' and x<0 then x=((x>>1)|(x&1))*2.0 end
    v=normalize_constant(x,e[2])
  elseif k=='&&' then v=constant_eval(e[2])~=0 and (constant_eval(e[3])~=0 and 1 or 0) or 0
  elseif k=='||' then v=constant_eval(e[2])~=0 and 1 or (constant_eval(e[3])~=0 and 1 or 0)
  elseif precedence[k] then
    local a,b=constant_eval(e[2]),constant_eval(e[3]);local unsigned=numeric[e.operand] and not numeric[e.operand][2]
    if k=='+' then v=a+b elseif k=='-' then v=a-b elseif k=='*' then v=a*b
    elseif k=='&' then v=a&b elseif k=='|' then v=a|b elseif k=='^' then v=a~b
    elseif k=='<<' then v=a<<(b&63)
    elseif k=='>>' then
      local n=numeric[e.operand];if n and n[1]<64 then a=a&((1<<n[1])-1) end
      v=a>>(b&63)
    elseif k=='/' and (numeric[e.operand] or {}).float then v=a/b
    elseif k=='/' or k=='%' then
      if b==0 then fail('sabit ifadede sıfıra bölme') end
      local q,r
      if unsigned then q,r=unsigned_div(a,b)
      elseif b==-1 then q,r=-a,0
      else q=a//b;if a%b~=0 and ((a<0)~=(b<0)) then q=q+1 end;r=a-q*b end
      v=k=='/' and q or r
    else
      local less=unsigned and unsigned_less(a,b) or (not unsigned and a<b)
      local equal=a==b
      local truth=(k=='==' and equal) or (k=='!=' and not equal) or (k=='<' and less) or (k=='<=' and (less or equal)) or (k=='>' and not less and not equal) or (k=='>=' and not less)
      if (numeric[e.operand] or {}).float then truth=(k=='==' and a==b) or (k=='!=' and a~=b) or (k=='<' and a<b) or (k=='<=' and a<=b) or (k=='>' and a>b) or (k=='>=' and a>=b) end
      v=truth and 1 or 0
    end
  else fail('sabit ifade yalnızca tamsayılar, sabitler ve sayısal dönüşümler içerebilir') end
  return normalize_constant(v,e.type)
end
resolve_constant=function(name)
  local c=constants[name];if not c then fail('tanımsız sabit: '..name) end
  if c.ready then return c end
  if c.busy then fail('döngüsel sabit: '..name) end
  if signatures[name] or valid_type[name] or builtins[name] or primitives[name] then fail('sabit adı çakışması: '..name) end
  if c.annotation and not numeric[c.annotation] then fail('sabit sayısal tür ister') end
  c.busy=true;c.type=infer(c.expr,c.annotation);c.value=constant_eval(c.expr);c.ready=true;c.busy=nil;return c
end
for _,cb in pairs(callbacks) do
  if #cb.args>32 or not valid_type[cb.result] then fail('geçersiz imza dönüşü/parametre sayısı') end
  for _,t in ipairs(cb.args) do if not valid_type[t] then fail('geçersiz imza parametre türü: '..t) end end
end
for name in pairs(structures) do layout_structure(name) end
for name in pairs(constants) do resolve_constant(name) end
if Y.gom_dosya then
  local ad
  for _,g in ipairs(global_order) do
    if g.readonly and not g.init then
      if ad then fail('--gom birden fazla boş tablo var; tablo=dosya yazın') end
      ad=g.name
    end
  end
  if not ad then fail('--gom için boş tablo yok') end
  if Y.gom[ad] then fail('--gom '..ad..' iki kez verildi') end
  Y.gom[ad]=Y.gom_dosya
end
local global_bytes={};local global_size=0;local readonly_size=0

for _,g in ipairs(global_order) do
  local count=1

  if g.count then
    infer(g.count,'i64');count=constant_eval(g.count)
    local limit=g.readonly and 268435456 or 16777216
    if count<1 or count>limit then fail('genel dizi boyutu 1..'..limit..' olmalı') end
  end
  local width=structures[g.element] and structures[g.element].size or (numeric[g.element] and numeric[g.element][1]//8 or 8)
  if width>268435456//count then fail('statik veri 256 MiB sınırını aşıyor') end
  local values={}
  if g.init then
    if structures[g.element] then fail('genel yapılar sıfır başlatılır; alanları başlangıçta atayın') end
    local list=g.count and g.init or {g.init}
    if g.count and #list>0 and type(list[1])~='table' then fail('genel dizi başlatıcısı {...} ister') end
    if #list>count then fail('genel dizi başlatıcısı fazla öğe içeriyor') end
    for _,e in ipairs(list) do
      infer(e,g.element)
      local v=constant_eval(e);values[#values+1]=numeric[g.element] and numeric[g.element].float and string.pack(g.element=='f32' and '<f' or '<d',v) or string.pack('<i'..width,normalize_constant(v,'i'..(width*8)))
    end
  end
  if Y.gom[g.name] then

    if not g.readonly then fail('--gom yalnız tablo için: '..g.name) end
    if g.init then fail('--gom tablosunun başlatıcısı olamaz: '..g.name) end
    local fh=io.open(Y.gom[g.name],'rb');if not fh then fail('--gom dosyası açılamadı: '..Y.gom[g.name]) end
    local bytes=fh:read('a');fh:close()
    if #bytes~=width*count then fail(string.format('--gom %s: tablo %d bayt, dosya %d bayt',g.name,width*count,#bytes)) end
    values={bytes};Y.gom[g.name]=nil
  else
    values[#values+1]=string.rep('\0',width*count-#values*width)
  end
  g.bytes=table.concat(values);g.zero=g.bytes:find('[^%z]')==nil
end
for n in pairs(Y.gom) do fail('--gom tablosu tanımlı değil: '..n) end
local layout_order={}
for _,g in ipairs(global_order) do if g.readonly then layout_order[#layout_order+1]=g end end
local readonly_count=#layout_order
for _,g in ipairs(global_order) do if not g.readonly and not g.zero then layout_order[#layout_order+1]=g end end
Y.initialized_count=#layout_order
for _,g in ipairs(global_order) do if not g.readonly and g.zero then layout_order[#layout_order+1]=g end end
Y.file_globals=0
for gi,g in ipairs(layout_order) do
  if global_size+#g.bytes+64>268435456 then fail('statik veri 256 MiB sınırını aşıyor') end
  local padding=(-global_size)%64;global_bytes[#global_bytes+1]=string.rep('\0',padding);global_size=global_size+padding;g.offset=global_size
  global_bytes[#global_bytes+1]=g.bytes;global_size=global_size+#g.bytes;g.bytes=nil
  if global_size>268435456 then fail('statik veri 256 MiB sınırını aşıyor') end
  if gi==readonly_count then
    local page=linux and target=='arm64' and 65536 or 4096
    local pad=(-global_size)%page;global_bytes[#global_bytes+1]=string.rep('\0',pad);global_size=global_size+pad;readonly_size=global_size
  end
  if gi==Y.initialized_count then Y.file_globals=global_size end
end
if Y.initialized_count==0 then Y.file_globals=global_size end
Y.file_globals=math.max(Y.file_globals,readonly_size)
global_bytes=table.concat(global_bytes)
assert(not global_bytes:find('[^%z]',Y.file_globals+1),'bss bölgesinde sıfır olmayan bayt')
local check_block
check_block=function(b,result,depth,cleanup)
  depth=depth or 0
  type_scopes[#type_scopes+1]={};local scope=type_scopes[#type_scopes]
  for _,n in ipairs(b) do
    location=n.line or location
    if n[1]=='scope' then check_block(n[2],result,depth,cleanup)
    elseif n[1]=='defer' then
      if cleanup then fail('ertele içinde ertele kullanılamaz') end
      check_block(n[2],result,0,true)
    elseif n[1]=='update' then
      local lhs=n[2];if lhs[1]~='var' and lhs[1]~='field' and lhs[1]~='index' then fail('bileşik atama değişken/alan/indeks ister') end
      local t=infer(lhs);if not numeric[t] then fail('bileşik atama sayısal hedef ister') end
      local root=lhs;while root[1]=='field' or root[1]=='index' do root=root[2] end
      if lhs.constant~=nil or (root.global and root.global.readonly) then fail('sabit/tablo değiştirilemez') end
      infer(n[3],t);infer({n[4],lhs,n[3]});n.type=t
    elseif n[1]=='kır' or n[1]=='sürdür' then
      if depth==0 then fail('döngü dışında '..n[1]) end
    elseif n[1]=='store' then
      local wanted=infer(n[2]);if (n[2].field and n[2].field.array) or (n[2][1]=='index' and structures[wanted]) then fail('dizi/yapı değeri topluca atanamaz; alanları veya bellek_kopyala kullanın') end
      local root=n[2];while root[1]=='field' or root[1]=='index' do root=root[2] end
      if root.global and root.global.readonly then fail('tablo değiştirilemez') end
      infer(n[3],wanted)
    elseif n[1]==':=' then
      if scope[n[2]] then fail('yinelenen değişken: '..n[2]) end
      if n[4] and not valid_type[n[4]] then fail('bilinmeyen tür: '..n[4]) end
      scope[n[2]]=infer(n[3],n[4])
    elseif n[1]=='=' then
      local _,constant,g=variable_type(n[2]);n.global=g;if g and (g.readonly or g.direct) then fail('genel yapı/dizi/tablo topluca atanamaz') end;if constant~=nil then fail('sabit değiştirilemez: '..n[2]) end
      if n[4] then fail('atamada tür yeniden bildirilemez') end
      infer(n[3],variable_type(n[2]))
    elseif n[1]=='eval' then infer(n[2])
    elseif n[1]=='return' then
      if cleanup then fail('ertele bloğundan dön kullanılamaz') end;infer(n[2],result)
    else
      local ct=infer(n[2]);if not numeric[ct] or numeric[ct].float then fail('koşul tamsayı veya karşılaştırma olmalı') end
      check_block(n[3],result,depth+(n[1]=='while' and 1 or 0),cleanup);if n[4] then check_block(n[4],result,depth,cleanup) end
      if n.step then check_block(n.step,result,depth+1,cleanup) end
    end
  end
  type_scopes[#type_scopes]=nil
end
if required_features>0 then table.insert(declarations.ana[3],1,{'if',{'==',{'call','komut_kümesi_uygun',{}},{'num',0}},{{'return',{'num',78}}}}) end
if Y.avx_vnni or instruction=='auto' or instruction=='avx512' or instruction=='avx512bw' or (target=='arm64' and instruction=='neon') then table.insert(declarations.ana[3],1,{'=','__t_cpu_cache',{'call','işlemci_özellikleri',{}}}) end
for _,fn in ipairs(functions) do
  type_scopes={{}}
  for i,n in ipairs(fn[2]) do
    if type_scopes[1][n] then fail('yinelenen parametre: '..n) end
    type_scopes[1][n]=fn[4][i]
  end
  check_block(fn[3],fn[5])
end

local function pure_constant(e)
  if (numeric[e.type] or {}).float or (numeric[e.operand] or {}).float then return false end
  if e[1]=='num' or e.constant~=nil then return true end
  if e[1]=='neg' or e[1]=='bitnot' then return pure_constant(e[2]) end
  if e[1]=='call' then
    if e[2]=='seç' then return pure_constant(e[3][1]) and pure_constant(e[3][2]) and pure_constant(e[3][3]) end
    return e[2]=='boyut' or (numeric[e[2]] and pure_constant(e[3][1]))
  end
  return precedence[e[1]]~=nil and pure_constant(e[2]) and pure_constant(e[3])
end
local leaf_inline={}
local pure_bit_call={bit_ters=true,bayt_ters=true,bit_say=true,ilk_bit=true,son_bit=true,adres_ekle=true}
local function safe_inline_argument(e)
  if e[1]=='num' or e[1]=='real' then return true end
  if e[1]=='var' then return not e.global or e.constant~=nil or e.global.direct end
  if e[1]=='neg' then return safe_inline_argument(e[2]) end
  if e[1]=='call' and numeric[e[2]] and not ((numeric[e[3][1].type] or {}).float and not numeric[e[2]].float) then return safe_inline_argument(e[3][1]) end
  if e[1]=='bitnot' then return safe_inline_argument(e[2]) end
  if precedence[e[1]] and e[1]~='/' and e[1]~='%' then return safe_inline_argument(e[2]) and safe_inline_argument(e[3]) end
  if e[1]=='call' and pure_bit_call[e[2]] then
    for _,a in ipairs(e[3]) do if not safe_inline_argument(a) then return false end end;return true
  end
  return false
end
local function leaf_size(e,params)
  if e[1]=='num' or e.constant~=nil or (e[1]=='var' and params[e[2]]) then return 1 end
  if e[1]=='neg' or e[1]=='bitnot' then return 1+leaf_size(e[2],params) end
  if e[1]=='call' and numeric[e[2]] then return leaf_size(e[3][1],params)+1 end
  if e[1]=='call' and e[2]=='seç' then return 1+leaf_size(e[3][1],params)+leaf_size(e[3][2],params)+leaf_size(e[3][3],params) end
  if e[1]=='call' and pure_bit_call[e[2]] then local n=1;for _,a in ipairs(e[3]) do n=n+leaf_size(a,params) end;return n end
  if e[1]=='field' then return 1+leaf_size(e[2],params) end
  if e[1]=='index' then return 1+leaf_size(e[2],params)+leaf_size(e[3],params) end
  if precedence[e[1]] then return 1+leaf_size(e[2],params)+leaf_size(e[3],params) end
  return 1000
end
if optimization>0 then
  for _,fn in ipairs(functions) do
    local params={};for i,n in ipairs(fn[2]) do params[n]=i end

    local defs={};local body=fn[3];local eligible=#body>=1 and #body<=5
    local function expand(e)
      if e[1]=='var' and e.constant==nil and not e.global and defs[e[2]] then return clone(defs[e[2]]) end
      local r=clone(e);for i,v in ipairs(e) do if type(v)=='table' then r[i]=expand(v) end end;return r
    end
    for i=1,#body-1 do
      local n=body[i]
      if n[1]~=':=' or not safe_inline_argument(n[3]) then eligible=false;break end
      defs[n[2]]=expand(n[3])
    end
    if eligible and body[#body][1]=='return' then
      local expr=expand(body[#body][2])
      if leaf_size(expr,params)<=64 then leaf_inline[fn[1]]={expr=expr,params=params} end
    end
  end
end
local function optimize(n)
  if type(n)~='table' then return n end
  for i,v in ipairs(n) do if type(v)=='table' then n[i]=optimize(v) end end
  if n.step then n.step=optimize(n.step) end
  if n[1]=='call' and n[2]=='seç' and pure_constant(n[3][1]) then
    local ok,value=pcall(constant_eval,n[3][1])
    if ok then return n[3][value~=0 and 2 or 3] end
  end
  if n[1]=='call' and leaf_inline[n[2]] then
    local fn=leaf_inline[n[2]];local safe=true
    for _,a in ipairs(n[3]) do if not safe_inline_argument(a) then safe=false end end
    if safe then
      local function substitute(e)
        if e[1]=='var' and e.constant==nil and fn.params[e[2]] then return clone(n[3][fn.params[e[2]]]) end
        local r=clone(e);for i,v in ipairs(e) do if type(v)=='table' then r[i]=substitute(v) end end;return r
      end
      n=substitute(fn.expr)
    end
  end
  if n.type and pure_constant(n) then

    local ok,value=pcall(constant_eval,n)
    if ok then return {'num',value,type=n.type} end
  end
  return n
end
if optimization>0 then for _,fn in ipairs(functions) do fn[3]=optimize(fn[3]) end end

local function allocate_registers(fn)
  local env={{}};local bindings={}
  local function binding(n)
    for i=#env,1,-1 do if env[i][n] then return env[i][n] end end
  end
  local function create(n)
    local b={score=0,id=#bindings+1};bindings[#bindings+1]=b;env[#env][n]=b;return b
  end
  fn.params={};for i,n in ipairs(fn[2]) do fn.params[i]=create(n) end
  local function expression(e,weight)
    if e[1]=='var' and e.constant==nil then e.binding=binding(e[2]);if e.binding then e.binding.score=e.binding.score+weight end end
    for _,v in ipairs(e) do if type(v)=='table' then expression(v,weight) end end
    if target=='x86_64' and e[1]=='call' and e[2]=='işlemci_özellikleri' then fn.needs_rbx=true end
    if e[1]=='ref' and e[2].binding then e[2].binding.addressed=true end
  end
  local walk
  walk=function(block,weight)
    env[#env+1]={}
    for _,n in ipairs(block) do
      local k=n[1]
      if k=='scope' or k=='defer' then walk(n[2],weight)
      elseif k==':=' then expression(n[3],weight);n.binding=create(n[2]);n.binding.score=weight
      elseif k=='=' then expression(n[3],weight);n.binding=binding(n[2]);if n.binding then n.binding.score=n.binding.score+weight end
      elseif k=='if' or k=='while' then
        local w=k=='while' and math.min(weight*10,10000) or weight
        expression(n[2],w);walk(n[3],w);if n[4] then walk(n[4],w) end;if n.step then walk(n.step,w) end
      else for _,v in ipairs(n) do if type(v)=='table' then expression(v,weight) end end end
    end
    env[#env]=nil
  end
  walk(fn[3],1)
  table.sort(bindings,function(a,b) return a.score==b.score and a.id<b.id or a.score>b.score end)
  local regs=target=='arm64' and {19,20,21,22,23,24,25,26,27,28} or {12,13,14,15,3}
  fn.saved={}
  if target=='arm64' and optimization>0 and fn.leaf then

    regs={8,7,6,5,4,3};local taken={}
    for i,b in ipairs(fn.params) do if i>=4 and i<=8 and not b.addressed then b.reg=i-1;taken[i-1]=true end end
    local free={};for _,r in ipairs(regs) do if not taken[r] then free[#free+1]=r end end
    local used=0
    for _,b in ipairs(bindings) do
      if not b.reg and not b.addressed and used<#free then used=used+1;b.reg=free[used] end
    end
  elseif optimization>0 then for _,b in ipairs(bindings) do
    if not b.addressed and #fn.saved<#regs then local r=regs[#fn.saved+1];b.reg=r;fn.saved[#fn.saved+1]=r end
  end end
  if fn.needs_rbx then local found=false;for _,r in ipairs(fn.saved) do if r==3 then found=true end end;if not found then fn.saved[#fn.saved+1]=3 end end
end

local leaf_safe_call={['seç']=true,['adres_ekle']=true,['gör']=true,['dizi_gör']=true,['bit_gör']=true,['boyut']=true,['adres']=true,['adres_bitleri']=true,['bayt_oku']=true,['bayt_yaz']=true,['sayı_oku']=true,['sayı_yaz']=true,['çarp_yüksek_u64']=true,['işlev_adresi']=true,['dizi']=true,['yerel']=true,['yerel_dizi']=true,['bit_say']=true,['ilk_bit']=true,['son_bit']=true,['bayt_ters']=true,['bit_ters']=true,['öngetir']=true,['işlemci_bekle']=true,['karekök']=true}
local function leaf_body(n)
  if type(n)~='table' then return true end
  if n[1]=='call' then
    local c=n[2]
    if not (leaf_safe_call[c] or numeric[c] or c:match('^[iuf]%d+_oku$') or c:match('^[iuf]%d+_yaz$') or c=='adres_oku' or c=='adres_yaz') then return false end
  end
  for _,v in ipairs(n) do if not leaf_body(v) then return false end end
  if n.step and not leaf_body(n.step) then return false end
  return true
end
for _,fn in ipairs(functions) do fn.leaf=leaf_body(fn[3]);allocate_registers(fn) end

local reachable={}
local visit_function
local function visit_node(n)
  if type(n)~='table' then return end
  if n[1]=='call' then
    if n[2]=='işlemci_özellikleri' and target=='arm64' then visit_function('__t_arm_features')
    elseif n[2]=='satır_topla_çıkar_i16' then visit_function('__t_satırlar_i16_düz')
    elseif n[2]=='satır_topla_çıkar_i8_i16' then visit_function('__t_satırlar_i8_i16_düz')
    elseif n[2]=='satır_topla_çıkar_karma' then visit_function('__t_satırlar_karma_düz')
    elseif n[2]=='satır_çarp_kırp_indis4_i8_i16_u8' then visit_function('__t_satır_çarp_kırp_indis4_düz')
    elseif n[2]=='indis4_u8' then visit_function('__t_indis4_düz')
    elseif n[2]=='çarp_kırp_indis4_i16_u8' then visit_function('__t_çarp_kırp_indis4_düz')
    elseif n[2]=='seyrek_karma_indis_u8_i8_i32' then visit_function('__t_seyrek_karma_indis_düz')
    elseif n[2]=='seyrek_çift_indis_u8_i16_i32' then visit_function('__t_seyrek_çift_indis_düz')
    elseif n[2]=='yoğun_çift_u8_i16_i32' then visit_function('__t_yoğun_çift_düz')
    elseif n[2]=='seyrek_blok_indis_u8_i8_i32' then visit_function('__t_seyrek_blok_indis_düz')
    elseif n[2]=='seyrek_blok_u8_i8_i32' then visit_function('__t_seyrek_blok_düz')
    elseif n[2]=='yoğun_blok_u8_i8_i32' then visit_function('__t_yoğun_blok_düz')
    elseif n[2]=='karışım_i32' then visit_function('__t_karışım_düz')
    elseif n[2]=='vektör_topla_çıkar_i16' then visit_function('__t_topla_çıkar_i16_düz')
    elseif n[2]=='vektör_topla_çıkar_i32' then visit_function('__t_topla_çıkar_i32_düz')
    elseif n[2]=='yoğun_i16' then visit_function('__t_yoğun_i16_düz')
    elseif n[2]=='ekle_relu512_i32_i16' then visit_function('__t_ekle_relu512_i32_i16_düz')
    elseif n[2]=='havuz_i16' then visit_function('__t_havuz_i16_düz')
    elseif n[2]=='taş_havuz_i16' then visit_function('__t_taş_havuz_i16_düz')
    elseif n[2]=='taşlar_havuz_i16' then visit_function('__t_taşlar_havuz_i16_düz')
    elseif n[2]=='işlev_adresi' then visit_function(n[3][1][2])
    elseif n[2]=='yeni_dizi' then visit_function('__t_array_alloc')
    elseif declarations[n[2]] then visit_function(n[2]) end
  end
  for _,v in ipairs(n) do if type(v)=='table' then visit_node(v) end end
  if n.step then visit_node(n.step) end
end
visit_function=function(name)
  if reachable[name] then return end;reachable[name]=true
  if declarations[name] then visit_node(declarations[name][3]) end
end
visit_function('ana');if windows then visit_function('__t_giriş') end
local main_entry='ana'
if reachable['argüman_sayısı'] or reachable['argüman_boyu'] or reachable['argüman_oku'] then
  if windows then
    table.insert(declarations['__t_giriş'][3],1,{'eval',{'call','__t_args_init',{},type='i64'}})
    visit_function('__t_args_init')
  else main_entry='__t_main';visit_function(main_entry) end
end

if Y.sayac and not windows and main_entry=='ana' then main_entry='__t_main';visit_function(main_entry) end
local selected={};for _,fn in ipairs(functions) do if reachable[fn[1]] then selected[#selected+1]=fn end end
functions=selected

local YBC,YBK
if arka=='yeni' or dokum then
  YBC={hata=fail,sayisal=numeric,yapilar=structures,genel=globals,ilkel=primitives,
       yerlesik=builtins,bildirim=declarations,geri=callbacks,sabit=constants,
       oncelik=precedence,isaretci=pointer_type,hedef=target,komut=instruction,
       opt=optimization}
  YBK=Y.kurucu(YBC)
  for _,fn in ipairs(functions) do
    location=fn.line or location
    fn.ir=YBK.kur(fn)
  end
  if arka=='yeni' and optimization>0 then

    local ir_tablo={}
    for _,fn in ipairs(functions) do ir_tablo[fn[1]]=fn.ir end

    local cagri_sayisi={}
    for _,fn in ipairs(functions) do
      for _,b in ipairs(fn.ir.bloklar) do
        for _,id in ipairs(b.k) do
          local t=fn.ir.d[id]
          if t.op=='cagri' and t.ad then cagri_sayisi[t.ad]=(cagri_sayisi[t.ad] or 0)+1 end
        end
      end
    end
    local az_cagri=tonumber(os.getenv('YB_INLINE_AZ_CAGRI') or '2')
    local az_siniri=tonumber(os.getenv('YB_INLINE_AZ') or '160')
    local x64_inline_ic={['vektör_topla_i32']=1,['vektör_topla_i16']=1,['vektör_çıkar_i16']=1,
      ['vektör_enbüyük_i16']=1,['vektör_topla_i16_i32']=1,['vektör_topla_i8_i16']=1,
      ['vektör_çıkar_i8_i16']=1,['nokta_u8_i8_i32']=1,['kırp_çift_i32_u8']=1,['çarp_kırp_i16_u8']=1}
    for _,fn in ipairs(functions) do
      local f=fn.ir
      Y.kopyalari_coz(f); Y.olu_ele(f)
      local maliyet,bloklar=Y.maliyet(f)
      local ozyineli=false
      for _,b in ipairs(f.bloklar) do
        for _,id in ipairs(b.k) do
          local t=f.d[id]
          if t.op=='cagri' and t.ad==fn[1] then ozyineli=true end
          if t.op=='ic' and not (os.getenv('YB_INLINE_IC')~='0' and ((target=='arm64' and t.ad~='seyrek_çift_indis_u8_i16_i32' and t.ad~='yoğun_çift_u8_i16_i32' and t.ad~='seyrek_karma_indis_u8_i8_i32' and t.ad~='çarp_kırp_indis4_i16_u8') or (Y.x64_ic_hizli and x64_inline_ic[t.ad]))) then ozyineli=true end
        end
      end
      if os.getenv('YB_INLINE_IZ') then io.stderr:write('INL '..fn[1]..' maliyet='..maliyet..' blok='..bloklar..'\n') end
      f.inline_uygun=(not ozyineli) and maliyet<=yb_inline and bloklar<=tonumber(os.getenv('YB_INLINE_BLOK') or '12')
                     and fn[1]~='ana' and fn[1]~='__t_main'

      local yaprak=true
      for _,b in ipairs(f.bloklar) do for _,id in ipairs(b.k) do local o=f.d[id].op; if o=='cagri' or o=='ic' then yaprak=false end end end
      f.inline_yaprak=(not ozyineli) and yaprak and maliyet<=Y.inline_yaprak_siniri and bloklar<=16
                      and fn[1]~='ana' and fn[1]~='__t_main'
      f.inline_az=(not ozyineli) and (cagri_sayisi[fn[1]] or 0)<=az_cagri and maliyet<=az_siniri and bloklar<=40
                  and fn[1]~='ana' and fn[1]~='__t_main'
      if f.inline_az and os.getenv('YB_INLINE_IZ') then io.stderr:write('INL-AZ '..fn[1]..' maliyet='..maliyet..' cagri='..(cagri_sayisi[fn[1]] or 0)..'\n') end
      local zorla=os.getenv('YB_INLINE_ZORLA')
      if zorla and not ozyineli then
        for ad in zorla:gmatch('[^,]+') do if ad==fn[1] then f.inline_uygun=true end end
      end

      f.inline_dongu=(not ozyineli) and maliyet<=Y.inline_dongu_siniri and bloklar<=24
                     and fn[1]~='ana' and fn[1]~='__t_main'

      f.inline_sicak=Y.profil_sicak and Y.profil_sicak[fn[1]] and (not ozyineli)
                     and maliyet<=Y.inline_sicak_siniri and bloklar<=40
                     and fn[1]~='ana' and fn[1]~='__t_main'
    end
    for _,fn in ipairs(functions) do
      local f=fn.ir
      f.blok_derinlik=nil
      if Y.inline_dongu_siniri>0 then
        Y.sirala(f); Y.baskinlik(f)
        local derin=Y.dongu_derinligi(f)
        f.blok_derinlik={}
        for _,b in ipairs(f.duz) do f.blok_derinlik[b]=derin[b.no] end
      end
      if Y.inline(fn.ir,ir_tablo) then Y.kopyalari_coz(fn.ir); Y.olu_ele(fn.ir) end
    end
  end
  if dokum then
    local h=assert(io.open(dokum,'w'))
    local toplam,en={},{}
    for _,fn in ipairs(functions) do
      h:write(Y.dokum(fn.ir),'\n\n')
      for o,c in pairs(Y.istatistik(fn.ir)) do toplam[o]=(toplam[o] or 0)+c end
      en[#en+1]={fn.ir.n,fn[1],#fn.ir.bloklar,fn.ir.yuva}
    end
    table.sort(en,function(a,b) return a[1]>b[1] end)
    h:write('=== komut sayilari ===\n')
    local liste={}
    for o,c in pairs(toplam) do liste[#liste+1]={c,o} end
    table.sort(liste,function(a,b) return a[1]>b[1] end)
    for _,x in ipairs(liste) do h:write(string.format('%8d %s\n',x[1],x[2])) end
    h:write('=== en buyuk islevler ===\n')
    for i=1,math.min(20,#en) do
      h:write(string.format('%8d deger %4d blok %8d yuva  %s\n',en[i][1],en[i][3],en[i][4],en[i][2]))
    end
    h:close()
    print('dokum: '..dokum)
  end
end

local code={};local labels={};local patches={};local serial=0
local function bytes(s) for i=1,#s do code[#code+1]=s:byte(i) end end
local function u32(n) bytes(string.pack('<I4',n & 0xffffffff)) end
local function hex(s) for b in s:gmatch('%x%x') do code[#code+1]=tonumber(b,16) end end
local function label() serial=serial+1;return serial end
local dead_after=-1;local x0_alias;local pending_marks={};local pending_at=-1
local function mark(l)
  if pending_at~=#code then pending_marks={};pending_at=#code end

  local p=patches[#patches]
  if p and p[3]=='b' and p[2]==l and p[1]==#code-4 then
    patches[#patches]=nil;for i=1,4 do code[#code]=nil end
    for _,m in ipairs(pending_marks) do labels[m]=#code end;pending_at=#code
  elseif p and p[3]=='rel32' and p[4]=='jmp' and p[2]==l and p[1]==#code-4 and code[#code-4]==0xe9 then

    local eski=#code
    patches[#patches]=nil;for i=1,5 do code[#code]=nil end
    for i=#Y.hizalar,1,-1 do if Y.hizalar[i][1]==eski then Y.hizalar[i][1]=#code else break end end
    for _,m in ipairs(pending_marks) do labels[m]=#code end;pending_at=#code
  end
  labels[l]=#code;pending_marks[#pending_marks+1]=l;dead_after=-1;x0_alias=nil;Y.son_isaret_konum=#code
end
local arm=target=='arm64'
local function jump(l,zero,call)
  if arm and not zero and not call and dead_after==#code then return end
  if arm then patches[#patches+1]={#code,l,zero and 'cbz' or (call and 'bl' or 'b')};u32(zero and 0xb4000000 or (call and 0x94000000 or 0x14000000))
    if not zero and not call then dead_after=#code end
  else
    if zero then hex('48 85 c0 0f 84') else hex(call and 'e8' or 'e9') end

    local bicim
    if not call then bicim=zero and 'jcc' or 'jmp' end
    patches[#patches+1]={#code,l,'rel32',bicim};u32(0)
  end
end
local slots=0;local scopes={};local function lookup(name)
  for i=#scopes,1,-1 do if scopes[i][name] then return scopes[i][name] end end
  fail('tanımsız değişken: '..name)
end
local function load(slot)
  if arm then u32(0xf94003e0 | ((slot-1)<<10)) else hex('48 8b 85');u32(windows and (slot-1)*8 or -slot*8) end
end
local function save(slot)
  if arm then u32(0xf90003e0 | ((slot-1)<<10)) else hex('48 89 85');u32(windows and (slot-1)*8 or -slot*8) end
end

local function move_register(dst,src)
  if dst==src then return end
  if arm then u32(0xaa0003e0 | (src<<16) | dst)
  else bytes(string.char((src>=8 and 0x4c or 0x48) | (dst>=8 and 1 or 0),0x89,0xc0 | ((src&7)<<3) | (dst&7))) end
end
local function frame_address(offset,reg)
  reg=reg or 0
  if offset<4096 then u32(0x910003a0 | (offset<<10) | reg)
  else
    u32(0x914003a0 | ((offset//4096)<<10) | reg)
    if offset%4096~=0 then u32(0x91000000 | ((offset%4096)<<10) | (reg<<5) | reg) end
  end
end
local function frame_memory(offset,reg,write)
  local base=29
  if offset>=32768 then frame_address(offset,16);base=16;offset=0 end
  u32((write and 0xf9000000 or 0xf9400000) | ((offset//8)<<10) | (base<<5) | reg)
end
local function local_load(s)
  if type(s)=='table' then if s.reg then move_register(0,s.reg);return end;s=s.slot end
  if arm then frame_memory((s-1)*8,0,false) else load(s) end
end
local function local_save(s)
  if type(s)=='table' then if s.reg then move_register(s.reg,0);x0_alias={b=s,at=#code};return end;s=s.slot end
  if arm then frame_memory((s-1)*8,0,true) else save(s) end
end
local entries={};for _,fn in ipairs(functions) do entries[fn[1]]=label() end
local data={}
Y.hizalar={}
local relocations={};local global_relocations={}
local function global_address(g)
  if arm then global_relocations[#global_relocations+1]={#code,g};u32(0x90000000);u32(0x91000000)
  else hex('48 8d 05');global_relocations[#global_relocations+1]={#code,g};u32(0) end
end
local function external(index)
  if arm and linux then
    relocations[#relocations+1]={#code,index};u32(0x90000010);u32(0xf9400210);u32(0xd63f0200)
  elseif arm then relocations[#relocations+1]={#code,index};u32(0x94000000)
  else
    hex((windows or linux) and 'ff 15' or 'e8');relocations[#relocations+1]={#code,index};u32(0)
  end
end
local function push()
  if arm then u32(0xf81f0fe0) else hex('48 83 ec 10 48 89 04 24') end
end
local function pop(reg)
  if arm then u32(0xf84107e0 | reg)
  else

    if reg>=8 then hex('4c') else hex('48') end
    bytes(string.char(0x8b,0x04 | ((reg&7)<<3),0x24));hex('48 83 c4 10')
  end
end
local function address(l)
  if arm then global_relocations[#global_relocations+1]={#code,{text_label=l}};u32(0x90000000);u32(0x91000000)
  else hex('48 8d 05');patches[#patches+1]={#code,l,'rel32'};u32(0) end
end
Y.address_register=function(l,reg)
  if not arm then fail('adres_register yalnız ARM64 için') end
  global_relocations[#global_relocations+1]={#code,{text_label=l}}
  u32(0x90000000 | reg)
  u32(0x91000000 | (reg<<5) | reg)
end
local function normalize(t,reg)
  local n=numeric[t or 'i64'];if not n or n.float or n[1]==64 then return end
  reg=reg or 0
  if arm then
    u32((n[2] and 0x93400000 or 0xd3400000) | ((n[1]-1)<<10) | (reg<<5) | reg)
  else
    local mod=0xc0|((reg&7)<<3)|(reg&7)
    if t=='u32' then if reg>=8 then bytes('\69') end;bytes(string.char(0x89,mod))
    else
      bytes(string.char(reg>=8 and 0x4d or 0x48))
      if t=='i32' then bytes(string.char(0x63,mod))
      else bytes(string.char(0x0f,assert(({i8=0xbe,u8=0xb6,i16=0xbf,u16=0xb7})[t]),mod)) end
    end
  end
end
local function field_address(e)
  return {'call','adres_ekle',{e[2],{'num',e.field.offset}}}
end
local function memory_node(lhs,value)
  local address,index,t
  if lhs[1]=='field' then address=field_address(lhs);index={'num',0};t=lhs.type
  else address=lhs[2];index=lhs[3];t=lhs.element end
  local stem=numeric[t] and t or 'adres'
  return {'call',stem..(value and '_yaz' or '_oku'),value and {address,index,value} or {address,index},type=t}
end
local generate

Y.args_push=function(e)
  if e.x64_hazir then return end
  for _,a in ipairs(e[3]) do generate(a);push() end
end
Y.simd_stubs={}; Y.simd_stub_order={}
function Y.simd_stub_register(key,blob,frame_bytes)
  local st=Y.simd_stubs[key]
  if not st then
    local lbl='__t_simd_'..key
    st={key=key,lbl=lbl,blob=blob,frame=frame_bytes}
    Y.simd_stubs[key]=st; Y.simd_stub_order[#Y.simd_stub_order+1]=st
  else
    assert(st.blob==blob and st.frame==frame_bytes,'simd stub mismatch: '..key)
  end
  return st.lbl
end
function Y.simd_call_arm(key,blob)
  if not Y.simd_stub then
    if Y.cekirdek_hiza>0 then local d=(-#code)%Y.cekirdek_hiza; for _=1,d//4 do u32(0xd503201f) end end
    hex(blob);return
  end
  jump(Y.simd_stub_register(key,blob,0),false,true)
end
function Y.simd_call_x64(key,blob,e,frame_bytes)
  if not Y.simd_stub then Y.args_push(e);hex(blob);return end
  if not e.x64_hazir then hex('48 83 ec 10');Y.args_push(e) end
  jump(Y.simd_stub_register(key,blob,frame_bytes),false,true)
end
local function fp_in(t,reg,source)
  if arm then u32((t=='f32' and 0x1e270000 or 0x9e670000) | (source<<5) | reg)
  else hex(t=='f32' and '66 0f 6e' or '66 48 0f 6e');bytes(string.char(0xc0 | (reg<<3) | source)) end
end
local function fp_out(t)
  if arm then u32(t=='f32' and 0x1e260000 or 0x9e660000) else hex(t=='f32' and '66 0f 7e c0' or '66 48 0f 7e c0') end
end
local function fp_compare(t) if arm then u32(t=='f32' and 0x1e212000 or 0x1e612000) else hex(t=='f32' and '0f 2e c1' or '66 0f 2e c1') end end
local function condition_branch(l,ac,xc)
  if arm then patches[#patches+1]={#code,l,'cond'..ac};u32(0x54000000|ac)
  else hex('0f');bytes(string.char(xc));patches[#patches+1]={#code,l,'rel32','jcc'};u32(0) end
end
local function scalar_leaf(e)
  if e[1]=='call' and numeric[e[2]] and numeric[e[2]][1]==64 and not numeric[e[2]].float and (numeric[e[3][1].type] or {})[1]==64 and not numeric[e[3][1].type].float then return scalar_leaf(e[3][1]) end

  if e[1]=='call' and (e[2]=='adres' or e[2]=='adres_bitleri') then return scalar_leaf(e[3][1]) end
  if e[1]=='call' and (e[2]=='gör' or e[2]=='dizi_gör') then return scalar_leaf(e[3][2]) end
  return e
end
local temp_depth=0
local temp_registers=arm and {9,10,11,12,13,14,15} or {10,11,8,9}
local function scratch_safe(e)
  if (numeric[e.type] or {}).float or (numeric[e.operand] or {}).float then return false end
  if e[1]=='num' or e[1]=='var' then return not e.global end
  if e[1]=='neg' or e[1]=='bitnot' then return scratch_safe(e[2]) end
  if e[1]=='call' and numeric[e[2]] and not numeric[e[2]].float then return scratch_safe(e[3][1]) end
  return precedence[e[1]]~=nil and scratch_safe(e[2]) and scratch_safe(e[3])
end
local function simple(e)
  e=scalar_leaf(e)
  return not (numeric[e.type] or {}).float and (e[1]=='num' or (e[1]=='var' and (e.constant~=nil or e.binding)))
end
local function immediate(value,reg)
  if arm then
    local chunks,z,n={},0,0
    for i=0,3 do chunks[i]=(value>>(i*16))&65535;if chunks[i]~=0 then z=z+1 end;if chunks[i]~=65535 then n=n+1 end end
    local invert=n<z;local fill=invert and 65535 or 0;local first=true
    for i=0,3 do
      if chunks[i]~=fill then
        if first then u32((invert and 0x92800000 or 0xd2800000) | (i<<21) | ((invert and (~chunks[i]&65535) or chunks[i])<<5) | reg);first=false
        else u32(0xf2800000 | (i<<21) | (chunks[i]<<5) | reg) end
      end
    end
    if first then u32((invert and 0x92800000 or 0xd2800000) | reg) end
  elseif value==0 then
    if reg>=8 then bytes('\69') end;bytes(string.char(0x31,0xc0|((reg&7)<<3)|(reg&7)))
  elseif value>0 and value<=0xffffffff then
    if reg>=8 then bytes('\65') end;bytes(string.char(0xb8|(reg&7)));u32(value)
  elseif value>=-2147483648 and value<0 then
    bytes(string.char(reg>=8 and 0x49 or 0x48,0xc7,0xc0|(reg&7)));u32(value)
  else bytes(string.char(reg>=8 and 0x49 or 0x48,0xb8|(reg&7)));bytes(string.pack('<i8',value)) end
end
local function generate_leaf(e,reg)
  e=scalar_leaf(e)
  if e[1]=='var' and e.constant==nil then
    local b=e.binding
    if b.reg then move_register(reg,b.reg)
    elseif arm then frame_memory((b.slot-1)*8,reg,false);normalize(e.type,reg)
    else bytes(string.char(reg>=8 and 0x4c or 0x48,0x8b,0x85 | ((reg&7)<<3)));u32(windows and (b.slot-1)*8 or -b.slot*8)
      normalize(e.type,reg)
    end
  else immediate(e.constant or e[2],reg) end
end
local H={}

local function global_address_reg(g,r)
  global_relocations[#global_relocations+1]={#code,g};u32(0x90000000|r);u32(0x91000000|(r<<5)|r)
end
local function yb_cpu_dal(bit,l)
  global_address_reg(globals.__t_cpu_cache,16)
  u32(0xf9400000|(16<<5)|16)
  u32(0x92000000|(H.encode_logical(bit)<<10)|(16<<5)|16)
  patches[#patches+1]={#code,l,'cbz'};u32(0xb4000000|16)
end

function H.x64_cpu_dal(bit,l)
  if bit>255 then

    hex('f7 05');global_relocations[#global_relocations+1]={#code,globals.__t_cpu_cache,bias=4};u32(0)
    u32(bit);condition_branch(l,0,0x84);return
  end
  hex('f6 05');global_relocations[#global_relocations+1]={#code,globals.__t_cpu_cache,bias=1};u32(0)
  bytes(string.char(bit&255));condition_branch(l,0,0x84)
end
local function memory_arguments(args,write)

  if optimization>0 and simple(args[2]) and (not write or simple(args[3])) then
    generate(args[1]);generate_leaf(args[2],1);if write then generate_leaf(args[3],2) end
  elseif arm and optimization>0 and not write and scratch_safe(args[2]) then

    local base=args[1];local inner,c=H.split_base(base)
    local rb=H.leaf_register(base)
    if rb then generate(args[2]);move_register(1,0);move_register(0,rb)
    elseif c>=0 and c<16777216 and H.leaf_register(inner) then generate(args[2]);move_register(1,0);generate(base)
    elseif temp_depth<#temp_registers then
      temp_depth=temp_depth+1;local t=temp_registers[temp_depth];generate(base);move_register(t,0);generate(args[2]);move_register(1,0);move_register(0,t);temp_depth=temp_depth-1
    else generate(base);push();generate(args[2]);move_register(1,0);pop(0) end
  else
    for _,a in ipairs(args) do generate(a);push() end
    if write then pop(2) end;pop(1);pop(0)
  end
end

H.arm_ops={['+']=0x8b000000,['-']=0xcb000000,['*']=0x9b007c00,['&']=0x8a000000,['|']=0xaa000000,['^']=0xca000000,['<<']=0x9ac02000,['>>']=0x9ac02400}
H.arm_logical={['&']=0x92000000,['|']=0xb2000000,['^']=0xd2000000}
H.signed_cond={['==']=0,['!=']=1,['<']=11,['>=']=10,['>']=12,['<=']=13}
H.unsigned_cond={['==']=0,['!=']=1,['<']=3,['>=']=2,['>']=8,['<=']=9}
H.mirrored={['<']='>',['>']='<',['<=']='>=',['>=']='<=',['==']='==',['!=']='!=',['+']='+',['*']='*',['&']='&',['|']='|',['^']='^'}
function H.is_float(e) return (numeric[e.type] or {}).float or (numeric[e.operand] or {}).float end
function H.leaf_register(e)
  e=scalar_leaf(e)
  if e[1]=='var' and e.constant==nil and not e.global and e.binding and e.binding.reg then return e.binding.reg end
end
function H.leaf_constant(e)
  e=scalar_leaf(e)
  if e[1]=='num' and math.type(e[2])=='integer' then return e[2] end
  if e[1]=='var' and e.constant~=nil and math.type(e.constant)=='integer' then return e.constant end
end

function H.encode_logical(v)
  if v==0 or v==-1 then return nil end
  local size=64
  while size>2 do
    local half=size//2;local mask=(1<<half)-1
    if (v & mask)~=((v>>half) & mask) then break end
    size=half
  end
  local full=size==64 and -1 or ((1<<size)-1)
  local elem=v & full;local ones=0
  for i=0,size-1 do if ((elem>>i)&1)==1 then ones=ones+1 end end
  if ones==0 or ones==size then return nil end
  local run=(1<<ones)-1
  for r=0,size-1 do
    local rot=r==0 and run or (((run>>r) | (run<<(size-r))) & full)
    if rot==elem then return ((size==64 and 1 or 0)<<12) | (r<<6) | (((~(2*size-1)) & 0x3f) | (ones-1)) end
  end
end
function H.arm_immediate(op,v)
  if op=='+' or op=='-' or H.signed_cond[op] then
    if v>=0 and v<4096 then return {'arith',v} elseif v<0 and v>-4096 then return {'arith_neg',-v} end
  elseif op=='<<' or op=='>>' then if v>=0 and v<64 then return {'shift',v} end
  elseif op=='*' then if v>0 and (v&(v-1))==0 then for i=0,62 do if v==(1<<i) then return {'shift',i} end end end
  elseif H.arm_logical[op] then local enc=H.encode_logical(v);if enc then return {'logical',enc} end end
end

function H.arm_operands(e)
  local op,l,r=e[1],e[2],e[3]
  if H.mirrored[op] and H.leaf_constant(l) and not H.leaf_constant(r) then op=H.mirrored[op];l,r=r,l end
  local c=H.leaf_constant(r);local imm=c and H.arm_immediate(op,c)
  local rl=H.leaf_register(l)
  if rl then
    if imm then return op,rl,nil,imm end
    local rr=H.leaf_register(r);if rr then return op,rl,rr end
    if simple(r) then generate_leaf(r,0);return op,rl,0 end
    generate(r);return op,rl,0
  end
  if simple(l) then
    if imm then generate_leaf(l,0);return op,0,nil,imm end
    local rr=H.leaf_register(r);if rr then generate_leaf(l,0);return op,0,rr end
    if simple(r) then generate_leaf(l,1);generate_leaf(r,0);return op,1,0 end
  end
  generate(l)
  if imm then return op,0,nil,imm end
  local rr=H.leaf_register(r);if rr then return op,0,rr end
  if simple(r) then generate_leaf(r,1);return op,0,1 end
  if temp_depth<#temp_registers and (scratch_safe(r) or H.pure(r)) then
    temp_depth=temp_depth+1;local t=temp_registers[temp_depth];move_register(t,0);generate(r);temp_depth=temp_depth-1;return op,t,0
  end
  push();generate(r);pop(1);return op,1,0
end
function H.arm_compare(e)
  local op,rn,rm,imm=H.arm_operands(e)
  if imm then u32((imm[1]=='arith' and 0xf100001f or 0xb100001f) | (imm[2]<<10) | (rn<<5))
  else u32(0xeb00001f | (rm<<16) | (rn<<5)) end
  local conds=(e.operand and numeric[e.operand] and not numeric[e.operand][2]) and H.unsigned_cond or H.signed_cond
  return conds[op]
end
function H.emit_arm_binary(e,dst)
  if H.signed_cond[e[1]] then u32(0x9a9f07e0 | ((H.arm_compare(e)~1)<<12) | dst);return end
  local op,rn,rm,imm=H.arm_operands(e)
  local bits=e.operand and numeric[e.operand] and numeric[e.operand][1] or 64
  if op=='>>' and bits<64 then u32(0xd3400002 | ((bits-1)<<10) | (rn<<5));rn=2 end
  if imm then
    if imm[1]=='arith' or imm[1]=='arith_neg' then
      local add=(op=='+')==(imm[1]=='arith')
      u32((add and 0x91000000 or 0xd1000000) | (imm[2]<<10) | (rn<<5) | dst)
    elseif imm[1]=='shift' then
      local sh=imm[2]
      if op=='>>' then u32(0xd340fc00 | (sh<<16) | (rn<<5) | dst)
      else u32(0xd3400000 | (((64-sh)%64)<<16) | ((63-sh)<<10) | (rn<<5) | dst) end
    else u32(H.arm_logical[op] | (imm[2]<<10) | (rn<<5) | dst) end
  else u32(H.arm_ops[op] | (rm<<16) | (rn<<5) | dst) end
  normalize(e.type,dst)
end
function H.arm_branchable(e) return arm and optimization>0 and (e[1]=='&&' or e[1]=='||' or (H.signed_cond[e[1]] and not H.is_float(e))) end

function H.x64_branch(e,l,truth)
  if arm or optimization==0 then return false end
  local op=e[1]
  if op=='&&' or op=='||' then
    if (op=='&&')~=truth then
      if truth then H.branch_true(e[2],l);H.branch_true(e[3],l)
      else H.branch_false(e[2],l);H.branch_false(e[3],l) end
    else
      local skip=label()
      if truth then H.branch_false(e[2],skip);H.branch_true(e[3],l)
      else H.branch_true(e[2],skip);H.branch_false(e[3],l) end
      mark(skip)
    end
    return true
  end
  if not H.signed_cond[op] or H.is_float(e) then return false end
  local c=H.leaf_constant(e[3]);generate(e[2])
  if c and c>=-2147483648 and c<=2147483647 then
    if c==0 then hex('48 85 c0')
    elseif c>=-128 and c<=127 then hex('48 83 f8');bytes(string.char(c&255))
    else hex('48 3d');u32(c&0xffffffff) end
  else
    if simple(e[3]) then generate_leaf(e[3],1)
    else push();generate(e[3]);move_register(1,0);pop(0) end
    hex('48 39 c8')
  end
  local unsigned=e.operand and numeric[e.operand] and not numeric[e.operand][2]
  local cc=({['==']=0x84,['!=']=0x85,['<']=unsigned and 0x82 or 0x8c,
    ['<=']=unsigned and 0x86 or 0x8e,['>']=unsigned and 0x87 or 0x8f,
    ['>=']=unsigned and 0x83 or 0x8d})[op]
  condition_branch(l,0,truth and cc or (cc~1));return true
end
H.branch_false=function(e,l)
  if H.x64_branch(e,l,false) then return end
  local op=e[1]
  if H.arm_branchable(e) then
    if op=='&&' then H.branch_false(e[2],l);H.branch_false(e[3],l);return end
    if op=='||' then local t=label();H.branch_true(e[2],t);H.branch_false(e[3],l);mark(t);return end
    if (op=='==' or op=='!=') and H.leaf_constant(e[3])==0 and not H.leaf_constant(e[2]) then
      local r=H.leaf_register(e[2]);if not r then generate(e[2]);r=0 end
      patches[#patches+1]={#code,l,op=='==' and 'cbnz' or 'cbz'};u32((op=='==' and 0xb5000000 or 0xb4000000) | r);return
    end
    condition_branch(l,H.arm_compare(e)~1,0);return
  end
  generate(e);jump(l,true)
end
H.branch_true=function(e,l)
  if H.x64_branch(e,l,true) then return end
  local op=e[1]
  if H.arm_branchable(e) then
    if op=='||' then H.branch_true(e[2],l);H.branch_true(e[3],l);return end
    if op=='&&' then local f=label();H.branch_false(e[2],f);H.branch_true(e[3],l);mark(f);return end
    if (op=='==' or op=='!=') and H.leaf_constant(e[3])==0 and not H.leaf_constant(e[2]) then
      local r=H.leaf_register(e[2]);if not r then generate(e[2]);r=0 end
      patches[#patches+1]={#code,l,op=='!=' and 'cbnz' or 'cbz'};u32((op=='!=' and 0xb5000000 or 0xb4000000) | r);return
    end
    condition_branch(l,H.arm_compare(e),0);return
  end
  generate(e)
  if arm then patches[#patches+1]={#code,l,'cbnz'};u32(0xb5000000)
  else hex('48 85 c0');condition_branch(l,0,0x85) end
end

H.pure_call={['seç']=true,['adres_ekle']=true,['gör']=true,['dizi_gör']=true,['bit_gör']=true,['boyut']=true,['adres']=true,['adres_bitleri']=true,['bayt_oku']=true,['sayı_oku']=true,['adres_oku']=true,['çarp_yüksek_u64']=true,['işlev_adresi']=true}
for k in pairs(pure_bit_call) do H.pure_call[k]=true end
function H.pure(e)
  local op=e[1]
  if H.is_float(e) then return false end
  if op=='num' or op=='string' or op=='global_address' or op=='var' then return true end
  if op=='neg' or op=='bitnot' or op=='field' then return H.pure(e[2]) end
  if op=='index' then return H.pure(e[2]) and H.pure(e[3]) end
  if op=='ref' then return e[2][1]=='var' or H.pure(e[2]) end
  if op=='call' then
    local n=e[2]
    if numeric[n] then return H.pure(e[3][1]) end
    if H.pure_call[n] or n:match('^[iu]%d+_oku$') then
      for _,a in ipairs(e[3]) do if not H.pure(a) then return false end end;return true
    end
    return false
  end
  if precedence[op] then return H.pure(e[2]) and H.pure(e[3]) end
  return false
end

H.arm_load_imm={u8=0x39400000,i8=0x39800000,u16=0x79400000,i16=0x79800000,u32=0xb9400000,i32=0xb9800000,f32=0xb9400000,u64=0xf9400000,i64=0xf9400000,f64=0xf9400000,adres=0xf9400000}
H.arm_store_imm={[8]=0x39000000,[16]=0x79000000,[32]=0xb9000000,[64]=0xf9000000}

H.arm_load_reg={u8=0x38606800,i8=0x38a06800,u16=0x78607800,i16=0x78a07800,u32=0xb8607800,i32=0xb8a07800,f32=0xb8607800,u64=0xf8607800,i64=0xf8607800,f64=0xf8607800,adres=0xf8607800}
H.arm_store_reg={[8]=0x38206800,[16]=0x78207800,[32]=0xb8207800,[64]=0xf8207800}

function H.split_base(base)
  local off=0
  while true do
    if base[1]=='field' and base.field and base.field.array then off=off+base.field.offset;base=base[2]
    elseif base[1]=='call' and base[2]=='adres_ekle' and H.leaf_constant(base[3][2]) then off=off+H.leaf_constant(base[3][2]);base=base[3][1]
    else return base,off end
  end
end

function H.arm_indexed_access(args,write,memtype,dest)
  dest=dest or 0
  local base,idx=args[1],args[2]
  local inner,off=H.split_base(base)
  local rb=H.leaf_register(inner)
  if not rb or off<0 or off>=16777216 then return false end
  local discard=H.discard;H.discard=false
  local width=memtype=='adres' and 64 or numeric[memtype][1]
  local ri=H.leaf_register(idx);local rv
  if write then
    local v=args[3];rv=H.leaf_register(v) or (H.leaf_constant(v)==0 and 31 or nil)
    local simple_idx=ri or simple(idx);local simple_v=rv or simple(v)
    if not simple_idx and not simple_v then return false end
    if not simple_v then generate(v);rv=0
    elseif not simple_idx then generate(idx);move_register(1,0);ri=1 end
    if not ri then generate_leaf(idx,1);ri=1 end
    if not rv then generate_leaf(v,2);rv=2 end
  else
    if not ri then
      if simple(idx) then generate_leaf(idx,1);ri=1
      elseif scratch_safe(idx) or H.pure(idx) then generate(idx);ri=0
      else return false end
    end
  end
  if off>0 then
    local rt=0;while rt==ri or rt==rv do rt=rt+1 end
    if off<4096 then u32(0x91000000 | (off<<10) | (rb<<5) | rt)
    else u32(0x91400000 | ((off>>12)<<10) | (rb<<5) | rt);if off%4096~=0 then u32(0x91000000 | ((off%4096)<<10) | (rt<<5) | rt) end end
    rb=rt
  end
  if write then
    u32(H.arm_store_reg[width] | (ri<<16) | (rb<<5) | rv);if not discard then move_register(0,rv) end
  else u32(H.arm_load_reg[memtype] | (ri<<16) | (rb<<5) | dest) end
  return true
end
function H.arm_memory_access(args,write,memtype,dest)
  dest=dest or 0
  local width=memtype=='adres' and 8 or numeric[memtype][1]//8
  local idx=H.leaf_constant(args[2]);if not idx then return false end
  local base,off=H.split_base(args[1])
  off=off+idx*width
  if off<0 or off%width~=0 or off>=16777216 then return false end
  local discard=H.discard;H.discard=false
  local rb=H.leaf_register(base)

  local g=(base[1]=='global_address' and base[2]) or (base[1]=='var' and base.global and base.global.direct and base.global)
  if g and emit=='exe' and not g.text_label then
    local rv
    if write then
      local v=args[3]
      if H.leaf_constant(v)==0 then rv=31 elseif H.leaf_register(v) then rv=H.leaf_register(v)
      elseif simple(v) then generate_leaf(v,2);rv=2 else generate(v);rv=0 end
    end
    local ra=write and 1 or dest
    local opcode=(write and H.arm_store_imm[width*8] or H.arm_load_imm[memtype]) | (ra<<5) | (write and rv or dest)
    global_relocations[#global_relocations+1]={#code,g,opcode=opcode,width=width,extra=off}
    u32(0x90000000 | ra);u32(opcode)
    if write and not discard then move_register(0,rv) end
    return true
  end

  local hi=0;if off//width>=4096 then hi=(off>>12)<<12;off=off-hi;if off//width>=4096 then return false end end
  local function base_into(rt)
    if hi>0 then u32(0x91400000 | ((hi>>12)<<10) | ((rb or 0)<<5) | rt);return rt end
    return rb or 0
  end
  if write then
    local v=args[3];local rv
    if H.leaf_constant(v)==0 then if not rb then generate(base) end;rv=31
    elseif H.leaf_register(v) then if not rb then generate(base) end;rv=H.leaf_register(v)
    elseif simple(v) then if not rb then generate(base) end;generate_leaf(v,2);rv=2
    elseif rb then generate(v);rv=0
    else generate(base);push();generate(v);move_register(2,0);pop(0);rv=2 end
    local rn=base_into(rv==1 and 2 or 1)
    u32(H.arm_store_imm[width*8] | ((off//width)<<10) | (rn<<5) | rv);if not discard then move_register(0,rv) end
  else
    if not rb then generate(base) end
    local rn=base_into(0)
    u32(H.arm_load_imm[memtype] | ((off//width)<<10) | (rn<<5) | dest)
  end
  return true
end

function H.arm_update(addr,rhs,op,t)
  local inner,off=H.split_base(addr)
  local rb=H.leaf_register(inner);local ri
  if not rb then
    if addr[1]=='call' and addr[2]=='adres_ekle' and addr[3][2][1]=='*' and H.leaf_constant(addr[3][2][3])==numeric[t][1]//8 then
      ri=H.leaf_register(addr[3][2][2]);rb=H.leaf_register(addr[3][1]);off=0
    end
    if not rb or not ri then return false end
  end
  local width=numeric[t][1]//8
  if off<0 or off%width~=0 or off//width>=4096 then return false end
  local c=H.leaf_constant(rhs);local imm=c and H.arm_immediate(op,c);local rr
  if imm then rr=nil elseif H.leaf_register(rhs) then rr=H.leaf_register(rhs) else generate(rhs);rr=0 end
  if ri then u32(H.arm_load_reg[t] | (ri<<16) | (rb<<5) | 1) else u32(H.arm_load_imm[t] | ((off//width)<<10) | (rb<<5) | 1) end
  local bits=numeric[t][1]
  local rn=1
  if op=='>>' and bits<64 then u32(0xd3400002 | ((bits-1)<<10) | (1<<5));rn=2 end
  if imm then
    if imm[1]=='arith' or imm[1]=='arith_neg' then
      local add=(op=='+')==(imm[1]=='arith');u32((add and 0x91000000 or 0xd1000000) | (imm[2]<<10) | (rn<<5))
    elseif imm[1]=='shift' then
      local sh=imm[2]
      if op=='>>' then u32(0xd340fc00 | (sh<<16) | (rn<<5)) else u32(0xd3400000 | (((64-sh)%64)<<16) | ((63-sh)<<10) | (rn<<5)) end
    else u32(H.arm_logical[op] | (imm[2]<<10) | (rn<<5)) end
  else u32(H.arm_ops[op] | (rr<<16) | (rn<<5)) end
  normalize(t,0)
  if ri then u32(H.arm_store_reg[bits] | (ri<<16) | (rb<<5)) else u32(H.arm_store_imm[bits] | ((off//width)<<10) | (rb<<5)) end
  return true
end

function H.load_into(e,dest)
  if e[1]=='field' and (not e.field or e.field.array) then return false end
  if e[1]=='index' and structures[e.element] then return false end
  if e[1]~='field' and e[1]~='index' then return false end
  local m=memory_node(e);local memtype=numeric[m.type] and m.type or 'adres'
  if (numeric[memtype] or {}).float then return false end
  return H.arm_memory_access(m[3],false,memtype,dest) or H.arm_indexed_access(m[3],false,memtype,dest)
end
 generate=function(e)
  local op=e[1]
  if op=='ybyuva' then

    if arm then frame_memory(e[2],0,false) else hex('48 8b 85');u32(e[2]) end
    return
  end
  if op=='ybreg' then

    if arm then move_register(0,e[2]) else move_register(0,e[2]) end
    return
  end
  if op=='real' or (op=='num' and (numeric[e.type] or {}).float) then
    local packed=string.pack(e.type=='f32' and '<f' or '<d',e[2])
    generate({'num',string.unpack(e.type=='f32' and '<I4' or '<i8',packed)});return
  elseif op=='bitnot' then
    generate(e[2]);if arm then u32(0xaa2003e0) else hex('48 f7 d0') end;normalize(e.type);return
  elseif op=='neg' then
    generate(e[2])
    if (numeric[e.type] or {}).float then
      if arm then u32(e.type=='f32' and 0xd2610000 or 0xd2410000)
      else hex('48 0f ba f8');bytes(string.char(e.type=='f32' and 31 or 63)) end
    elseif arm then u32(0xcb0003e0) else hex('48 f7 d8') end
    normalize(e.type);return
  elseif op=='num' then
    immediate(e[2],0)
  elseif op=='string' then
    if e[2]:find('\0',1,true) then fail('metin içinde NUL desteklenmiyor') end
    local l=label();data[#data+1]={l,e[2]..'\0'}
    address(l)
  elseif op=='ref' then
    local lhs=e[2]
    if lhs[1]=='var' then
      if lhs.global then global_address(lhs.global)
      else local b=lhs.binding;assert(b and b.slot and not b.reg,'adres alınan değişken yığında olmalı')
        if arm then frame_address((b.slot-1)*8) else hex('48 8d 85');u32(windows and (b.slot-1)*8 or -b.slot*8) end
      end
    elseif lhs[1]=='field' then generate(field_address(lhs))
    else generate({'call','adres_ekle',{lhs[2],{'*',lhs[3],{'num',structures[lhs.type] and structures[lhs.type].size or numeric[lhs.type][1]//8}}}}) end
    return
  elseif op=='global_address' then global_address(e[2])
  elseif op=='var' then
    if e.global then
      if e.global.direct then global_address(e.global)
      else generate({'call',(numeric[e.type] and e.type or 'adres')..'_oku',{{'global_address',e.global},{'num',0}},type=e.type}) end
    elseif e.constant~=nil then generate({'num',e.constant,type=e.type})
    else

      local b=e.binding or lookup(e[2])
      if x0_alias and x0_alias.b==b and x0_alias.at==#code then return end
      local_load(b)
      if not (type(b)=='table' and b.reg) then normalize(e.type) end
    end
    return
  elseif op=='field' then
    if e.field.array then generate(field_address(e)) else generate(memory_node(e)) end
    return
  elseif op=='index' then
    if structures[e.element] then generate({'call','adres_ekle',{e[2],{'*',e[3],{'num',structures[e.element].size}}}})
    else generate(memory_node(e)) end
    return
  elseif op=='ybslot' then fail('x64_hazir: yerlesik argumani yeniden uretilemez ('..tostring(e.ad)..')')
  elseif op=='call' then
    local special=e[2]
    if arm and instruction=='neon' and (special=='karışım4_i32' or special=='kaydır_kırp_i16_u8') then
      local mix=special=='karışım4_i32'
      if not e.yb_hazir then
        Y.args_push(e)
        for r=#e[3]-1,0,-1 do pop(r) end
      end
      local loop,tail,done,bad,exit=label(),label(),label(),label(),label()
      local nreg=mix and 5 or 2
      u32(0xf100001f | (nreg<<5));condition_branch(bad,11,0)
      if not mix then
        u32(0xf1003c7f);condition_branch(bad,8,0)
        u32(0xf103fc9f);condition_branch(bad,8,0)
      end
      local snippets={
        mix_init='c4 0c 04 4e e5 0c 04 4e 06 0d 04 4e 27 0d 04 4e',
        mix_body='20 04 c1 3c 41 04 c1 3c 62 04 c1 3c 83 04 c1 3c 00 9c a4 4e 20 94 a5 4e 40 94 a6 4e 60 94 a7 4e 00 04 81 3c a5 10 00 d1',
        mix_tail='2a 44 40 b8 4b 44 40 b8 6c 44 40 b8 8d 44 40 b8 4a 7d 06 1b 6a 29 07 1b 8a 29 08 1b aa 29 09 1b 0a 44 00 b8 a5 04 00 d1',
        clip16_init='e5 03 03 4b a3 0c 02 4e 01 84 00 4f 82 0c 02 4e',
        clip16_body='20 04 c1 3c 00 44 63 4e 00 64 61 4e 00 6c 62 4e 00 28 21 2e 00 84 00 fc 42 20 00 d1',
        clip16_tail='25 24 80 78 a5 28 c3 9a bf 00 00 f1 e5 b3 85 9a bf 00 04 eb 85 c0 85 9a 05 14 00 38 42 04 00 d1'}
      local key=mix and 'mix' or 'clip16';hex(snippets[key..'_init'])
      if not mix then

        local big=label();mark(big);u32(0xf100001f | (nreg<<5) | (32<<10));condition_branch(loop,11,0)
        hex('24 20 df 4c 84 44 63 4e a5 44 63 4e c6 44 63 4e e7 44 63 4e 84 64 61 4e a5 64 61 4e c6 64 61 4e e7 64 61 4e 84 6c 62 4e a5 6c 62 4e c6 6c 62 4e e7 6c 62 4e 84 28 21 0e a4 28 21 4e c6 28 21 0e e6 28 21 4e 04 18 81 ac 42 80 00 d1');jump(big)
      end
      mark(loop);u32(0xf100001f | (nreg<<5) | ((mix and 4 or 8)<<10));condition_branch(tail,11,0)
      hex(snippets[key..'_body']);jump(loop)
      mark(tail);u32(0xf100001f | (nreg<<5));condition_branch(done,13,0)
      hex(snippets[key..'_tail']);jump(tail)
      mark(done);generate({'num',0});jump(exit);mark(bad);generate({'num',-1});mark(exit);return
    end
    if special=='seç' then
      local c,a,b=e[3][1],e[3][2],e[3][3]
      if arm and optimization>0 and simple(a) and simple(b) and not H.is_float(c) then
        local cond
        if H.signed_cond[c[1]] then cond=H.arm_compare(c) else generate(c);u32(0xf100001f);cond=1 end
        local ra=H.leaf_register(a);if not ra then generate_leaf(a,1);ra=1 end
        local rb=H.leaf_register(b);if not rb then generate_leaf(b,2);rb=2 end
        u32(0x9a800000 | (rb<<16) | (cond<<12) | (ra<<5));return
      end
      local no,done=label(),label();H.branch_false(c,no)
      generate(a);jump(done);mark(no);generate(b);mark(done);return
    end
    if not arm and Y.avx_vnni and
       (special=='seyrek_blok_indis_u8_i8_i32' or special=='yoğun_blok_u8_i8_i32') then
      local fallback,done=label(),label()
      H.x64_cpu_dal(4096,fallback)
      Y.args_push(e)

      local avx_vnni_sparse='48 83 7c 24 20 20 0f 85 c9 00 00 00 48 83 7c 24 30 00 0f 8c a7 00 00 00 48 f7 44 24 30 03 00 00 00 0f 85 98 00 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 8b 00 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 7f 7d 48 8b 44 24 70 4c 8b 44 24 40 48 8b 4c 24 10 48 8b 54 24 60 4c 8b 54 24 50 c4 c1 7e 6f 00 c4 c1 7e 6f 48 20 c4 c1 7e 6f 50 40 c4 c1 7e 6f 58 60 4d 85 c9 74 31 44 0f b7 19 c4 a2 7d 58 24 9a 49 c1 e3 07 4d 01 d3 c4 c2 5d 50 03 c4 c2 5d 50 4b 20 c4 c2 5d 50 53 40 c4 c2 5d 50 5b 60 48 83 c1 02 49 ff c9 75 cf c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00 e9 cc 03 00 00 48 83 7c 24 20 20 0f 85 50 02 00 00 48 83 7c 24 30 00 0f 8c 2e 02 00 00 48 f7 44 24 30 03 00 00 00 0f 85 1f 02 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 12 02 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f 00 02 00 00 48 83 ec 40 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 48 8b 84 24 b0 00 00 00 4c 8b 84 24 80 00 00 00 48 8b 4c 24 50 48 8b 94 24 a0 00 00 00 4c 8b 94 24 90 00 00 00 c5 fd ef c0 c5 f5 ef c9 c5 ed ef d2 c5 e5 ef db c5 dd ef e4 c5 d5 ef ed c5 cd ef f6 c5 c5 ef ff 4d 85 c9 0f 84 a2 00 00 00 44 0f b7 19 c4 22 79 58 04 9a c4 42 7d 30 c0 49 c1 e3 07 4d 01 d3 c4 42 7d 20 0b c4 41 35 f5 c8 c4 c1 7d fe c1 c4 42 7d 20 4b 10 c4 41 35 f5 c8 c4 c1 75 fe c9 c4 42 7d 20 4b 20 c4 41 35 f5 c8 c4 c1 6d fe d1 c4 42 7d 20 4b 30 c4 41 35 f5 c8 c4 c1 65 fe d9 c4 42 7d 20 4b 40 c4 41 35 f5 c8 c4 c1 5d fe e1 c4 42 7d 20 4b 50 c4 41 35 f5 c8 c4 c1 55 fe e9 c4 42 7d 20 4b 60 c4 41 35 f5 c8 c4 c1 4d fe f1 c4 42 7d 20 4b 70 c4 41 35 f5 c8 c4 c1 45 fe f9 48 83 c1 02 49 ff c9 0f 85 5e ff ff ff c4 e2 7d 02 c0 c4 c3 7d 39 c0 01 c4 c1 79 6c c0 c4 c1 79 fe 00 c5 fa 7f 00 c4 e2 75 02 c9 c4 c3 7d 39 c8 01 c4 c1 71 6c c8 c4 c1 71 fe 48 10 c5 fa 7f 48 10 c4 e2 6d 02 d2 c4 c3 7d 39 d0 01 c4 c1 69 6c d0 c4 c1 69 fe 50 20 c5 fa 7f 50 20 c4 e2 65 02 db c4 c3 7d 39 d8 01 c4 c1 61 6c d8 c4 c1 61 fe 58 30 c5 fa 7f 58 30 c4 e2 5d 02 e4 c4 c3 7d 39 e0 01 c4 c1 59 6c e0 c4 c1 59 fe 60 40 c5 fa 7f 60 40 c4 e2 55 02 ed c4 c3 7d 39 e8 01 c4 c1 51 6c e8 c4 c1 51 fe 68 50 c5 fa 7f 68 50 c4 e2 4d 02 f6 c4 c3 7d 39 f0 01 c4 c1 49 6c f0 c4 c1 49 fe 70 60 c5 fa 7f 70 60 c4 e2 45 02 ff c4 c3 7d 39 f8 01 c4 c1 41 6c f8 c4 c1 41 fe 78 70 c5 fa 7f 78 70 c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 48 83 c4 40 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00 e9 70 01 00 00 48 8b 44 24 70 4c 8b 44 24 40 4c 8b 54 24 20 48 83 7c 24 30 00 0f 8c 47 01 00 00 48 f7 44 24 30 03 00 00 00 0f 85 38 01 00 00 4d 85 d2 0f 8e 2f 01 00 00 49 f7 c2 0f 00 00 00 0f 85 22 01 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 15 01 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f 03 01 00 00 48 8b 4c 24 10 4c 8b 0c 24 c5 fd ef c0 c5 f5 ef c9 c5 ed ef d2 c5 e5 ef db 4d 85 c9 74 63 44 0f b7 19 48 8b 54 24 60 c4 a2 79 58 24 9a c4 e2 7d 30 e4 4c 0f af 5c 24 20 49 c1 e3 02 4c 03 5c 24 50 c4 c2 7d 20 2b c5 d5 f5 ec c5 fd fe c5 c4 c2 7d 20 6b 10 c5 d5 f5 ec c5 f5 fe cd c4 c2 7d 20 6b 20 c5 d5 f5 ec c5 ed fe d5 c4 c2 7d 20 6b 30 c5 d5 f5 ec c5 e5 fe dd 48 83 c1 02 49 ff c9 75 9d c4 e2 7d 02 c0 c4 e3 7d 39 c4 01 c5 f9 6c c4 c4 c1 79 fe 00 c5 fa 7f 00 c4 e2 75 02 c9 c4 e3 7d 39 cc 01 c5 f1 6c cc c4 c1 71 fe 48 10 c5 fa 7f 48 10 c4 e2 6d 02 d2 c4 e3 7d 39 d4 01 c5 e9 6c d4 c4 c1 69 fe 50 20 c5 fa 7f 50 20 c4 e2 65 02 db c4 e3 7d 39 dc 01 c5 e1 6c dc c4 c1 61 fe 58 30 c5 fa 7f 58 30 48 83 44 24 50 40 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 01 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 ec 80'
      local avx_vnni_dense='48 83 3c 24 10 0f 85 a4 00 00 00 4c 8b 4c 24 10 4d 85 c9 0f 8c 83 00 00 00 49 f7 c1 07 00 00 00 75 7a 48 8b 44 24 50 48 8b 4c 24 40 48 8b 54 24 30 4c 8b 44 24 20 c4 c1 7e 6f 00 c4 c1 7e 6f 48 20 c5 ed ef d2 c5 e5 ef db 41 bb 80 80 80 80 c4 c1 79 6e eb c4 e2 7d 58 ed 4d 85 c9 74 29 c4 e2 7d 58 21 c4 e2 5d 50 02 c4 e2 5d 50 4a 20 c4 e2 55 50 12 c4 e2 55 50 5a 20 48 83 c1 04 48 83 c2 40 49 83 e9 04 75 d7 c5 fd fa c2 c5 f5 fa cb c5 fe 7f 00 c5 fe 7f 48 20 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60 e9 50 01 00 00 48 8b 44 24 50 4c 8b 44 24 20 4c 8b 14 24 4c 8b 4c 24 10 4d 85 c9 0f 88 26 01 00 00 49 f7 c1 07 00 00 00 0f 85 19 01 00 00 4d 85 d2 0f 8e 10 01 00 00 49 f7 c2 0f 00 00 00 0f 85 03 01 00 00 48 8b 4c 24 40 48 8b 54 24 30 4c 8b 4c 24 10 c5 fd ef c0 c5 f5 ef c9 c5 ed ef d2 c5 e5 ef db 4d 85 c9 74 5e 44 8b 19 41 81 f3 80 80 80 80 c4 c1 79 6e e3 c4 e2 79 20 e4 c4 e2 7d 59 e4 c4 e2 7d 20 2a c5 d5 f5 ec c5 fd fe c5 c4 e2 7d 20 6a 10 c5 d5 f5 ec c5 f5 fe cd c4 e2 7d 20 6a 20 c5 d5 f5 ec c5 ed fe d5 c4 e2 7d 20 6a 30 c5 d5 f5 ec c5 e5 fe dd 48 83 c1 04 48 83 c2 40 49 83 e9 04 75 a2 c4 e2 7d 02 c0 c4 e3 7d 39 c4 01 c5 f9 6c c4 c4 c1 79 fe 00 c5 fa 7f 00 c4 e2 75 02 c9 c4 e3 7d 39 cc 01 c5 f1 6c cc c4 c1 71 fe 48 10 c5 fa 7f 48 10 c4 e2 6d 02 d2 c4 e3 7d 39 d4 01 c5 e9 6c d4 c4 c1 69 fe 50 20 c5 fa 7f 50 20 c4 e2 65 02 db c4 e3 7d 39 dc 01 c5 e1 6c dc c4 c1 61 fe 58 30 c5 fa 7f 58 30 48 89 54 24 30 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 01 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60'
      hex(special=='seyrek_blok_indis_u8_i8_i32' and avx_vnni_sparse or avx_vnni_dense)
      jump(done);mark(fallback)
      Y.avx_vnni=false;generate(e);Y.avx_vnni=true;mark(done);return
    end

    local block_kernel=({['yoğun_blok_u8_i8_i32']='dense',['karışım_i32']='mix',
      ['vektör_topla_çıkar_i16']='fused16',['vektör_topla_çıkar_i32']='fused32'})[special]
    if not arm and block_kernel and instruction~='scalar' then
      local vnni_done
      if block_kernel=='dense' and (instruction=='avx512' or instruction=='avx512bw' or (instruction=='auto' and Y.avx512_auto)) then

        local fallback=label();vnni_done=label()
        H.x64_cpu_dal(128,fallback)
        Y.args_push(e)
        local dense_vnni='48 8b 44 24 50 4c 8b 44 24 20 4c 8b 14 24 4c 8b 4c 24 10 4d 85 c9 0f 88 d7 00 00 00 49 f7 c1 07 00 00 00 0f 85 ca 00 00 00 4d 85 d2 0f 8e c1 00 00 00 49 f7 c2 0f 00 00 00 0f 85 b4 00 00 00 41 bb 80 80 80 80 62 c2 7d 48 7c c3 48 8b 4c 24 40 48 8b 54 24 30 4c 8b 4c 24 10 62 f1 7d 48 ef c0 62 f1 75 48 ef c9 62 f1 6d 48 ef d2 62 f1 65 48 ef db 4d 85 c9 74 43 62 f2 7d 48 58 21 62 f1 fe 48 6f 2a 62 f2 5d 48 50 c5 62 f2 7d 40 50 d5 62 f2 7d 48 58 61 01 62 f1 fe 48 6f 6a 01 62 f2 5d 48 50 cd 62 f2 7d 40 50 dd 48 83 c1 08 48 81 c2 80 00 00 00 49 83 e9 08 75 bd 62 f1 7d 48 fe c1 62 f1 6d 48 fe d3 62 f1 7d 48 fa c2 62 d1 7d 48 fe 00 62 f1 fe 48 7f 00 48 89 54 24 30 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 5c ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60'
        hex(dense_vnni);jump(vnni_done);mark(fallback)
      end
      if instruction=='auto' then
        local done=label()
        for _,choice in ipairs({{7,'avx2'},{3,'avx'}}) do
          local next_label=label()
          generate({'==',{'&',{'var','__t_cpu_cache',global=globals.__t_cpu_cache,type='u64'},{'num',choice[1],type='u64'},type='u64',operand='u64'},{'num',choice[1],type='u64'},type='i64',operand='u64'})
          jump(next_label,true);instruction=choice[2];generate(e);instruction='auto';jump(done);mark(next_label)
        end
        instruction='sse2';generate(e);instruction='auto';mark(done);if vnni_done then mark(vnni_done) end;return
      end
      local profile=(instruction=='avx512' or instruction=='avx512bw') and 'avx2' or instruction
      local snippets={
        fused16_sse2='48 8b 44 24 40 48 8b 4c 24 30 48 8b 54 24 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 0f 88 c7 00 00 00 49 83 f9 20 0f 8c 89 00 00 00 f3 0f 6f 01 f3 0f 6f 22 66 0f fd c4 f3 41 0f 6f 20 66 0f f9 c4 f3 0f 6f 49 10 f3 0f 6f 62 10 66 0f fd cc f3 41 0f 6f 60 10 66 0f f9 cc f3 0f 6f 51 20 f3 0f 6f 62 20 66 0f fd d4 f3 41 0f 6f 60 20 66 0f f9 d4 f3 0f 6f 59 30 f3 0f 6f 62 30 66 0f fd dc f3 41 0f 6f 60 30 66 0f f9 dc f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 48 83 c0 40 48 83 c1 40 48 83 c2 40 49 83 c0 40 49 83 e9 20 e9 6d ff ff ff 4d 85 c9 74 2b 44 0f bf 11 44 0f bf 1a 45 01 da 45 0f bf 18 45 29 da 66 44 89 10 48 83 c0 02 48 83 c1 02 48 83 c2 02 49 83 c0 02 49 ff c9 eb d0 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 50',
        fused32_sse2='48 8b 44 24 40 48 8b 4c 24 30 48 8b 54 24 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 0f 88 bd 00 00 00 49 83 f9 10 0f 8c 89 00 00 00 f3 0f 6f 01 f3 0f 6f 22 66 0f fe c4 f3 41 0f 6f 20 66 0f fa c4 f3 0f 6f 49 10 f3 0f 6f 62 10 66 0f fe cc f3 41 0f 6f 60 10 66 0f fa cc f3 0f 6f 51 20 f3 0f 6f 62 20 66 0f fe d4 f3 41 0f 6f 60 20 66 0f fa d4 f3 0f 6f 59 30 f3 0f 6f 62 30 66 0f fe dc f3 41 0f 6f 60 30 66 0f fa dc f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 48 83 c0 40 48 83 c1 40 48 83 c2 40 49 83 c0 40 49 83 e9 10 e9 6d ff ff ff 4d 85 c9 74 21 44 8b 11 44 03 12 45 2b 10 44 89 10 48 83 c0 04 48 83 c1 04 48 83 c2 04 49 83 c0 04 49 ff c9 eb da 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 50',
        mix_sse2='48 8b 44 24 50 4c 8b 4c 24 20 4d 85 c9 0f 88 bd 00 00 00 49 f7 c1 0f 00 00 00 0f 85 b0 00 00 00 48 83 3c 24 00 0f 8e a5 00 00 00 4d 85 c9 0f 84 98 00 00 00 66 0f ef c0 66 0f ef c9 48 8b 4c 24 40 48 8b 54 24 10 4c 8b 14 24 66 0f 6e 22 66 0f 70 e4 00 f3 0f 6f 11 66 0f 6f da 66 0f f4 d4 66 0f 73 d3 20 66 0f f4 dc 66 0f 70 d2 88 66 0f 70 db 88 66 0f 62 d3 66 0f fe c2 f3 0f 6f 51 10 66 0f 6f da 66 0f f4 d4 66 0f 73 d3 20 66 0f f4 dc 66 0f 70 d2 88 66 0f 70 db 88 66 0f 62 d3 66 0f fe ca 48 03 4c 24 30 48 83 c2 08 49 ff ca 75 9a f3 0f 7f 00 f3 0f 7f 48 10 48 83 c0 20 48 83 44 24 40 20 49 83 e9 08 e9 5f ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 60',
        dense_sse2='48 8b 44 24 50 4c 8b 44 24 20 4c 8b 14 24 4c 8b 4c 24 10 4d 85 c9 0f 88 77 01 00 00 49 f7 c1 07 00 00 00 0f 85 6a 01 00 00 4d 85 d2 0f 8e 61 01 00 00 49 f7 c2 0f 00 00 00 0f 85 54 01 00 00 48 8b 4c 24 40 48 8b 54 24 30 4c 8b 4c 24 10 66 0f ef c0 66 0f ef c9 66 0f ef d2 66 0f ef db 4d 85 c9 0f 84 86 00 00 00 44 8b 19 41 81 f3 80 80 80 80 66 41 0f 6e e3 66 0f 60 e4 66 0f 71 e4 08 66 0f 70 e4 44 f3 0f 7e 2a 66 0f 60 ed 66 0f 71 e5 08 66 0f f5 ec 66 0f fe c5 f3 0f 7e 6a 08 66 0f 60 ed 66 0f 71 e5 08 66 0f f5 ec 66 0f fe cd f3 0f 7e 6a 10 66 0f 60 ed 66 0f 71 e5 08 66 0f f5 ec 66 0f fe d5 f3 0f 7e 6a 18 66 0f 60 ed 66 0f 71 e5 08 66 0f f5 ec 66 0f fe dd 48 83 c1 04 48 83 c2 40 49 83 e9 04 0f 85 7a ff ff ff 66 0f 70 e0 b1 66 0f fe c4 66 0f 70 c0 88 f3 41 0f 7e 20 66 0f fe c4 66 0f d6 00 66 0f 70 e1 b1 66 0f fe cc 66 0f 70 c9 88 f3 41 0f 7e 60 08 66 0f fe cc 66 0f d6 48 08 66 0f 70 e2 b1 66 0f fe d4 66 0f 70 d2 88 f3 41 0f 7e 60 10 66 0f fe d4 66 0f d6 50 10 66 0f 70 e3 b1 66 0f fe dc 66 0f 70 db 88 f3 41 0f 7e 60 18 66 0f fe dc 66 0f d6 58 18 48 83 c0 20 49 83 c0 20 49 83 ea 08 74 22 49 f7 c2 08 00 00 00 74 0b 48 83 44 24 30 20 e9 be fe ff ff 48 83 ea 20 48 89 54 24 30 e9 b0 fe ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 60',
        fused16_avx='48 8b 44 24 40 48 8b 4c 24 30 48 8b 54 24 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 0f 88 c7 00 00 00 49 83 f9 20 0f 8c 89 00 00 00 c5 fa 6f 01 c5 fa 6f 22 c5 f9 fd c4 c4 c1 7a 6f 20 c5 f9 f9 c4 c5 fa 6f 49 10 c5 fa 6f 62 10 c5 f1 fd cc c4 c1 7a 6f 60 10 c5 f1 f9 cc c5 fa 6f 51 20 c5 fa 6f 62 20 c5 e9 fd d4 c4 c1 7a 6f 60 20 c5 e9 f9 d4 c5 fa 6f 59 30 c5 fa 6f 62 30 c5 e1 fd dc c4 c1 7a 6f 60 30 c5 e1 f9 dc c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 48 83 c0 40 48 83 c1 40 48 83 c2 40 49 83 c0 40 49 83 e9 20 e9 6d ff ff ff 4d 85 c9 74 2b 44 0f bf 11 44 0f bf 1a 45 01 da 45 0f bf 18 45 29 da 66 44 89 10 48 83 c0 02 48 83 c1 02 48 83 c2 02 49 83 c0 02 49 ff c9 eb d0 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 50',
        fused32_avx='48 8b 44 24 40 48 8b 4c 24 30 48 8b 54 24 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 0f 88 bd 00 00 00 49 83 f9 10 0f 8c 89 00 00 00 c5 fa 6f 01 c5 fa 6f 22 c5 f9 fe c4 c4 c1 7a 6f 20 c5 f9 fa c4 c5 fa 6f 49 10 c5 fa 6f 62 10 c5 f1 fe cc c4 c1 7a 6f 60 10 c5 f1 fa cc c5 fa 6f 51 20 c5 fa 6f 62 20 c5 e9 fe d4 c4 c1 7a 6f 60 20 c5 e9 fa d4 c5 fa 6f 59 30 c5 fa 6f 62 30 c5 e1 fe dc c4 c1 7a 6f 60 30 c5 e1 fa dc c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 48 83 c0 40 48 83 c1 40 48 83 c2 40 49 83 c0 40 49 83 e9 10 e9 6d ff ff ff 4d 85 c9 74 21 44 8b 11 44 03 12 45 2b 10 44 89 10 48 83 c0 04 48 83 c1 04 48 83 c2 04 49 83 c0 04 49 ff c9 eb da 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 50',
        mix_avx='48 8b 44 24 50 4c 8b 4c 24 20 4d 85 c9 0f 88 b5 00 00 00 49 f7 c1 0f 00 00 00 0f 85 a8 00 00 00 48 83 3c 24 00 0f 8e 9d 00 00 00 4d 85 c9 0f 84 90 00 00 00 c5 f9 ef c0 c5 f1 ef c9 48 8b 4c 24 40 48 8b 54 24 10 4c 8b 14 24 c5 f9 6e 22 c5 f9 70 e4 00 c5 fa 6f 11 c5 e1 73 d2 20 c5 e9 f4 d4 c5 e1 f4 dc c5 f9 70 d2 88 c5 f9 70 db 88 c5 e9 62 d3 c5 f9 fe c2 c5 fa 6f 51 10 c5 e1 73 d2 20 c5 e9 f4 d4 c5 e1 f4 dc c5 f9 70 d2 88 c5 f9 70 db 88 c5 e9 62 d3 c5 f1 fe ca 48 03 4c 24 30 48 83 c2 08 49 ff ca 75 a2 c5 fa 7f 00 c5 fa 7f 48 10 48 83 c0 20 48 83 44 24 40 20 49 83 e9 08 e9 67 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60',
        dense_avx='48 8b 44 24 50 4c 8b 44 24 20 4c 8b 14 24 4c 8b 4c 24 10 4d 85 c9 0f 88 77 01 00 00 49 f7 c1 07 00 00 00 0f 85 6a 01 00 00 4d 85 d2 0f 8e 61 01 00 00 49 f7 c2 0f 00 00 00 0f 85 54 01 00 00 48 8b 4c 24 40 48 8b 54 24 30 4c 8b 4c 24 10 c5 f9 ef c0 c5 f1 ef c9 c5 e9 ef d2 c5 e1 ef db 4d 85 c9 0f 84 86 00 00 00 44 8b 19 41 81 f3 80 80 80 80 c4 c1 79 6e e3 c5 d9 60 e4 c5 d9 71 e4 08 c5 f9 70 e4 44 c5 fa 7e 2a c5 d1 60 ed c5 d1 71 e5 08 c5 d1 f5 ec c5 f9 fe c5 c5 fa 7e 6a 08 c5 d1 60 ed c5 d1 71 e5 08 c5 d1 f5 ec c5 f1 fe cd c5 fa 7e 6a 10 c5 d1 60 ed c5 d1 71 e5 08 c5 d1 f5 ec c5 e9 fe d5 c5 fa 7e 6a 18 c5 d1 60 ed c5 d1 71 e5 08 c5 d1 f5 ec c5 e1 fe dd 48 83 c1 04 48 83 c2 40 49 83 e9 04 0f 85 7a ff ff ff c5 f9 70 e0 b1 c5 f9 fe c4 c5 f9 70 c0 88 c4 c1 7a 7e 20 c5 f9 fe c4 c5 f9 d6 00 c5 f9 70 e1 b1 c5 f1 fe cc c5 f9 70 c9 88 c4 c1 7a 7e 60 08 c5 f1 fe cc c5 f9 d6 48 08 c5 f9 70 e2 b1 c5 e9 fe d4 c5 f9 70 d2 88 c4 c1 7a 7e 60 10 c5 e9 fe d4 c5 f9 d6 50 10 c5 f9 70 e3 b1 c5 e1 fe dc c5 f9 70 db 88 c4 c1 7a 7e 60 18 c5 e1 fe dc c5 f9 d6 58 18 48 83 c0 20 49 83 c0 20 49 83 ea 08 74 22 49 f7 c2 08 00 00 00 74 0b 48 83 44 24 30 20 e9 be fe ff ff 48 83 ea 20 48 89 54 24 30 e9 b0 fe ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60',
        fused16_avx2='48 8b 44 24 40 48 8b 4c 24 30 48 8b 54 24 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 0f 88 d2 00 00 00 49 83 f9 40 0f 8c 94 00 00 00 c5 fe 6f 01 c5 fe 6f 22 c5 fd fd c4 c4 c1 7e 6f 20 c5 fd f9 c4 c5 fe 6f 49 20 c5 fe 6f 62 20 c5 f5 fd cc c4 c1 7e 6f 60 20 c5 f5 f9 cc c5 fe 6f 51 40 c5 fe 6f 62 40 c5 ed fd d4 c4 c1 7e 6f 60 40 c5 ed f9 d4 c5 fe 6f 59 60 c5 fe 6f 62 60 c5 e5 fd dc c4 c1 7e 6f 60 60 c5 e5 f9 dc c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 48 05 80 00 00 00 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 81 c0 80 00 00 00 49 83 e9 40 e9 62 ff ff ff 4d 85 c9 74 2b 44 0f bf 11 44 0f bf 1a 45 01 da 45 0f bf 18 45 29 da 66 44 89 10 48 83 c0 02 48 83 c1 02 48 83 c2 02 49 83 c0 02 49 ff c9 eb d0 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 50',
        fused32_avx2='48 8b 44 24 40 48 8b 4c 24 30 48 8b 54 24 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 0f 88 c8 00 00 00 49 83 f9 20 0f 8c 94 00 00 00 c5 fe 6f 01 c5 fe 6f 22 c5 fd fe c4 c4 c1 7e 6f 20 c5 fd fa c4 c5 fe 6f 49 20 c5 fe 6f 62 20 c5 f5 fe cc c4 c1 7e 6f 60 20 c5 f5 fa cc c5 fe 6f 51 40 c5 fe 6f 62 40 c5 ed fe d4 c4 c1 7e 6f 60 40 c5 ed fa d4 c5 fe 6f 59 60 c5 fe 6f 62 60 c5 e5 fe dc c4 c1 7e 6f 60 60 c5 e5 fa dc c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 48 05 80 00 00 00 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 81 c0 80 00 00 00 49 83 e9 20 e9 62 ff ff ff 4d 85 c9 74 21 44 8b 11 44 03 12 45 2b 10 44 89 10 48 83 c0 04 48 83 c1 04 48 83 c2 04 49 83 c0 04 49 ff c9 eb da 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 50',
        mix_avx2='48 8b 44 24 50 4c 8b 4c 24 20 4d 85 c9 78 6e 49 f7 c1 0f 00 00 00 75 65 48 83 3c 24 00 7e 5e 4d 85 c9 74 55 c5 fd ef c0 c5 f5 ef c9 48 8b 4c 24 40 48 8b 54 24 10 4c 8b 14 24 c4 e2 7d 58 22 c4 e2 5d 40 11 c5 fd fe c2 c4 e2 5d 40 51 20 c5 f5 fe ca 48 03 4c 24 30 48 83 c2 08 49 ff ca 75 da c5 fe 7f 00 c5 fe 7f 48 20 48 83 c0 40 48 83 44 24 40 40 49 83 e9 10 eb a6 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60',
        dense_avx2='48 8b 44 24 50 4c 8b 44 24 20 4c 8b 14 24 4c 8b 4c 24 10 4d 85 c9 0f 88 26 01 00 00 49 f7 c1 07 00 00 00 0f 85 19 01 00 00 4d 85 d2 0f 8e 10 01 00 00 49 f7 c2 0f 00 00 00 0f 85 03 01 00 00 48 8b 4c 24 40 48 8b 54 24 30 4c 8b 4c 24 10 c5 fd ef c0 c5 f5 ef c9 c5 ed ef d2 c5 e5 ef db 4d 85 c9 74 5e 44 8b 19 41 81 f3 80 80 80 80 c4 c1 79 6e e3 c4 e2 79 20 e4 c4 e2 7d 59 e4 c4 e2 7d 20 2a c5 d5 f5 ec c5 fd fe c5 c4 e2 7d 20 6a 10 c5 d5 f5 ec c5 f5 fe cd c4 e2 7d 20 6a 20 c5 d5 f5 ec c5 ed fe d5 c4 e2 7d 20 6a 30 c5 d5 f5 ec c5 e5 fe dd 48 83 c1 04 48 83 c2 40 49 83 e9 04 75 a2 c4 e2 7d 02 c0 c4 e3 7d 39 c4 01 c5 f9 6c c4 c4 c1 79 fe 00 c5 fa 7f 00 c4 e2 75 02 c9 c4 e3 7d 39 cc 01 c5 f1 6c cc c4 c1 71 fe 48 10 c5 fa 7f 48 10 c4 e2 6d 02 d2 c4 e3 7d 39 d4 01 c5 e9 6c d4 c4 c1 69 fe 50 20 c5 fa 7f 50 20 c4 e2 65 02 db c4 e3 7d 39 dc 01 c5 e1 6c dc c4 c1 61 fe 58 30 c5 fa 7f 58 30 48 89 54 24 30 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 01 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60',
      }
      Y.args_push(e)
      hex(assert(snippets[block_kernel..'_'..profile]));if vnni_done then mark(vnni_done) end;return
    end
    if special=='satır_topla_çıkar_karma' then

      if arm and instruction=='neon' then
        if not e.yb_hazir then
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        local satir_karma_neon='ab 30 40 a9 ad 38 41 a9 5f 00 00 f1 eb 27 00 54 bf 01 00 f1 ab 27 00 54 df 01 00 f1 6b 27 00 54 6b 01 0d eb 2b 27 00 54 8c 01 0e eb eb 26 00 54 5f 00 02 f1 61 0f 00 54 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad 8d 03 00 b4 6a 84 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 86 60 4e 31 86 61 4e 52 86 62 4e 73 86 63 4e 94 86 64 4e b5 86 65 4e d6 86 66 4e f7 86 67 4e 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 18 87 60 4e 39 87 61 4e 5a 87 62 4e 7b 87 63 4e 9c 87 64 4e bd 87 65 4e de 87 66 4e ff 87 67 4e ad 05 00 f1 c1 fc ff 54 0b 03 00 b4 6a 84 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e 6b 05 00 f1 41 fd ff 54 8e 03 00 b4 8a 84 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 86 60 6e 31 86 61 6e 52 86 62 6e 73 86 63 6e 94 86 64 6e b5 86 65 6e d6 86 66 6e f7 86 67 6e 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 18 87 60 6e 39 87 61 6e 5a 87 62 6e 7b 87 63 6e 9c 87 64 6e bd 87 65 6e de 87 66 6e ff 87 67 6e ce 05 00 f1 c1 fc ff 54 0c 03 00 b4 8a 84 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 18 33 24 0e 39 33 24 4e 5a 33 25 0e 7b 33 25 4e 9c 33 26 0e bd 33 26 4e de 33 27 0e ff 33 27 4e 8c 05 00 f1 41 fd ff 54 10 44 00 ad 12 4c 01 ad 14 54 02 ad 16 5c 03 ad 18 64 04 ad 1a 6c 05 ad 1c 74 06 ad 1e 7c 07 ad 00 00 80 d2 bc 00 00 14 65 0c 0d 8b 86 0c 0e 8b 07 00 80 d2 5f 00 02 f1 cb 11 00 54 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad e8 03 03 aa e9 03 0d aa a9 03 00 b4 0a 85 40 f8 4a 05 07 8b 40 05 40 ad 10 86 60 4e 31 86 61 4e 40 05 41 ad 52 86 60 4e 73 86 61 4e 40 05 42 ad 94 86 60 4e b5 86 61 4e 40 05 43 ad d6 86 60 4e f7 86 61 4e 40 05 44 ad 18 87 60 4e 39 87 61 4e 40 05 45 ad 5a 87 60 4e 7b 87 61 4e 40 05 46 ad 9c 87 60 4e bd 87 61 4e 40 05 47 ad de 87 60 4e ff 87 61 4e 29 05 00 f1 a1 fc ff 54 e8 03 04 aa e9 03 0e aa a9 03 00 b4 0a 85 40 f8 4a 05 07 8b 40 05 40 ad 10 86 60 6e 31 86 61 6e 40 05 41 ad 52 86 60 6e 73 86 61 6e 40 05 42 ad 94 86 60 6e b5 86 61 6e 40 05 43 ad d6 86 60 6e f7 86 61 6e 40 05 44 ad 18 87 60 6e 39 87 61 6e 40 05 45 ad 5a 87 60 6e 7b 87 61 6e 40 05 46 ad 9c 87 60 6e bd 87 61 6e 40 05 47 ad de 87 60 6e ff 87 61 6e 29 05 00 f1 a1 fc ff 54 e8 03 05 aa e9 03 0b aa 69 03 00 b4 0a 85 40 f8 4a 01 07 8b 40 05 40 ad 42 0d 41 ad 40 41 80 f9 40 61 80 f9 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 40 05 42 ad 42 0d 43 ad 18 13 20 0e 39 13 20 4e 5a 13 21 0e 7b 13 21 4e 9c 13 22 0e bd 13 22 4e de 13 23 0e ff 13 23 4e 29 05 00 f1 e1 fc ff 54 e8 03 06 aa e9 03 0c aa 69 03 00 b4 0a 85 40 f8 4a 01 07 8b 40 05 40 ad 42 0d 41 ad 40 41 80 f9 40 61 80 f9 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 40 05 42 ad 42 0d 43 ad 18 33 20 0e 39 33 20 4e 5a 33 21 0e 7b 33 21 4e 9c 33 22 0e bd 33 22 4e de 33 23 0e ff 33 23 4e 29 05 00 f1 e1 fc ff 54 10 44 00 ad 12 4c 01 ad 14 54 02 ad 16 5c 03 ad 18 64 04 ad 1a 6c 05 ad 1c 74 06 ad 1e 7c 07 ad 00 00 04 91 21 00 04 91 e7 00 02 91 42 00 02 d1 72 ff ff 17 c2 04 00 b4 2f 24 40 78 e8 03 03 aa e9 03 0d aa c9 00 00 b4 0a 85 40 f8 50 79 67 78 ef 01 10 0b 29 05 00 f1 81 ff ff 54 e8 03 04 aa e9 03 0e aa c9 00 00 b4 0a 85 40 f8 50 79 67 78 ef 01 10 4b 29 05 00 f1 81 ff ff 54 e8 03 05 aa e9 03 0b aa c9 00 00 b4 0a 85 40 f8 50 69 e7 38 ef 01 10 0b 29 05 00 f1 81 ff ff 54 e8 03 06 aa e9 03 0c aa c9 00 00 b4 0a 85 40 f8 50 69 e7 38 ef 01 10 4b 29 05 00 f1 81 ff ff 54 0f 24 00 78 e7 04 00 91 42 04 00 d1 db ff ff 17 00 00 80 d2 02 00 00 14 00 00 80 92'
        if linux then satir_karma_neon='ab 30 40 a9 ad 38 41 a9 5f 00 00 f1 2b 2b 00 54 bf 01 00 f1 eb 2a 00 54 df 01 00 f1 ab 2a 00 54 6b 01 0d eb 6b 2a 00 54 8c 01 0e eb 2b 2a 00 54 5f 00 02 f1 a1 12 00 54 7f 09 00 f1 eb 00 00 54 69 0c 0d 8b 2a 3d 40 a9 40 01 80 f9 40 21 80 f9 e0 01 80 f9 e0 21 80 f9 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad 8d 03 00 b4 6a 84 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 86 60 4e 31 86 61 4e 52 86 62 4e 73 86 63 4e 94 86 64 4e b5 86 65 4e d6 86 66 4e f7 86 67 4e 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 18 87 60 4e 39 87 61 4e 5a 87 62 4e 7b 87 63 4e 9c 87 64 4e bd 87 65 4e de 87 66 4e ff 87 67 4e ad 05 00 f1 c1 fc ff 54 ab 03 00 b4 6a 84 40 f8 7f 11 00 f1 8d 00 00 54 6f 0c 40 f9 e0 01 80 f9 e0 21 80 f9 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e 6b 05 00 f1 a1 fc ff 54 9f 09 00 f1 eb 00 00 54 89 0c 0e 8b 2a 3d 40 a9 40 01 80 f9 40 21 80 f9 e0 01 80 f9 e0 21 80 f9 8e 03 00 b4 8a 84 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 86 60 6e 31 86 61 6e 52 86 62 6e 73 86 63 6e 94 86 64 6e b5 86 65 6e d6 86 66 6e f7 86 67 6e 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 18 87 60 6e 39 87 61 6e 5a 87 62 6e 7b 87 63 6e 9c 87 64 6e bd 87 65 6e de 87 66 6e ff 87 67 6e ce 05 00 f1 c1 fc ff 54 ac 03 00 b4 8a 84 40 f8 9f 11 00 f1 8d 00 00 54 8f 0c 40 f9 e0 01 80 f9 e0 21 80 f9 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 18 33 24 0e 39 33 24 4e 5a 33 25 0e 7b 33 25 4e 9c 33 26 0e bd 33 26 4e de 33 27 0e ff 33 27 4e 8c 05 00 f1 a1 fc ff 54 10 44 00 ad 12 4c 01 ad 14 54 02 ad 16 5c 03 ad 18 64 04 ad 1a 6c 05 ad 1c 74 06 ad 1e 7c 07 ad 00 00 80 d2 bc 00 00 14 65 0c 0d 8b 86 0c 0e 8b 07 00 80 d2 5f 00 02 f1 cb 11 00 54 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad e8 03 03 aa e9 03 0d aa a9 03 00 b4 0a 85 40 f8 4a 05 07 8b 40 05 40 ad 10 86 60 4e 31 86 61 4e 40 05 41 ad 52 86 60 4e 73 86 61 4e 40 05 42 ad 94 86 60 4e b5 86 61 4e 40 05 43 ad d6 86 60 4e f7 86 61 4e 40 05 44 ad 18 87 60 4e 39 87 61 4e 40 05 45 ad 5a 87 60 4e 7b 87 61 4e 40 05 46 ad 9c 87 60 4e bd 87 61 4e 40 05 47 ad de 87 60 4e ff 87 61 4e 29 05 00 f1 a1 fc ff 54 e8 03 04 aa e9 03 0e aa a9 03 00 b4 0a 85 40 f8 4a 05 07 8b 40 05 40 ad 10 86 60 6e 31 86 61 6e 40 05 41 ad 52 86 60 6e 73 86 61 6e 40 05 42 ad 94 86 60 6e b5 86 61 6e 40 05 43 ad d6 86 60 6e f7 86 61 6e 40 05 44 ad 18 87 60 6e 39 87 61 6e 40 05 45 ad 5a 87 60 6e 7b 87 61 6e 40 05 46 ad 9c 87 60 6e bd 87 61 6e 40 05 47 ad de 87 60 6e ff 87 61 6e 29 05 00 f1 a1 fc ff 54 e8 03 05 aa e9 03 0b aa 69 03 00 b4 0a 85 40 f8 4a 01 07 8b 40 05 40 ad 42 0d 41 ad 40 41 80 f9 40 61 80 f9 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 40 05 42 ad 42 0d 43 ad 18 13 20 0e 39 13 20 4e 5a 13 21 0e 7b 13 21 4e 9c 13 22 0e bd 13 22 4e de 13 23 0e ff 13 23 4e 29 05 00 f1 e1 fc ff 54 e8 03 06 aa e9 03 0c aa 69 03 00 b4 0a 85 40 f8 4a 01 07 8b 40 05 40 ad 42 0d 41 ad 40 41 80 f9 40 61 80 f9 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 40 05 42 ad 42 0d 43 ad 18 33 20 0e 39 33 20 4e 5a 33 21 0e 7b 33 21 4e 9c 33 22 0e bd 33 22 4e de 33 23 0e ff 33 23 4e 29 05 00 f1 e1 fc ff 54 10 44 00 ad 12 4c 01 ad 14 54 02 ad 16 5c 03 ad 18 64 04 ad 1a 6c 05 ad 1c 74 06 ad 1e 7c 07 ad 00 00 04 91 21 00 04 91 e7 00 02 91 42 00 02 d1 72 ff ff 17 c2 04 00 b4 2f 24 40 78 e8 03 03 aa e9 03 0d aa c9 00 00 b4 0a 85 40 f8 50 79 67 78 ef 01 10 0b 29 05 00 f1 81 ff ff 54 e8 03 04 aa e9 03 0e aa c9 00 00 b4 0a 85 40 f8 50 79 67 78 ef 01 10 4b 29 05 00 f1 81 ff ff 54 e8 03 05 aa e9 03 0b aa c9 00 00 b4 0a 85 40 f8 50 69 e7 38 ef 01 10 0b 29 05 00 f1 81 ff ff 54 e8 03 06 aa e9 03 0c aa c9 00 00 b4 0a 85 40 f8 50 69 e7 38 ef 01 10 4b 29 05 00 f1 81 ff ff 54 0f 24 00 78 e7 04 00 91 42 04 00 d1 db ff ff 17 00 00 80 d2 02 00 00 14 00 00 80 92' end
        Y.simd_call_arm('satir_karma_neon',satir_karma_neon);return
      end
      local wide_done
      if not arm and (instruction=='avx512bw' or (instruction=='auto' and Y.avx512_auto)) then
        local satir_karma_avx512bw='4c 8b 04 24 48 8b 54 24 30 48 85 d2 0f 8c 35 08 00 00 4d 8b 48 10 4d 85 c9 0f 8c 28 08 00 00 4d 8b 50 18 4d 85 d2 0f 8c 1b 08 00 00 49 8b 00 4c 29 c8 0f 8c 0f 08 00 00 49 8b 48 08 4c 29 d1 0f 8c 02 08 00 00 48 81 fa 80 00 00 00 0f 85 e3 01 00 00 49 89 c3 48 89 ca 4c 89 54 24 08 48 8b 44 24 50 48 8b 4c 24 40 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 4c 8b 44 24 20 4d 85 c9 74 27 4d 8b 10 62 c1 7d 40 fd 02 62 c1 75 40 fd 4a 01 62 c1 6d 40 fd 52 02 62 c1 65 40 fd 5a 03 49 83 c0 08 49 ff c9 75 d9 49 83 eb 04 7e 4a 4d 8b 10 49 8b 48 20 0f 18 09 0f 18 49 40 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 49 83 c0 08 49 ff cb 75 b6 49 83 c3 04 74 3f 4d 8b 10 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 49 83 c0 08 49 ff cb 75 c1 4c 8b 44 24 10 4c 8b 4c 24 08 4d 85 c9 74 27 4d 8b 10 62 c1 7d 40 f9 02 62 c1 75 40 f9 4a 01 62 c1 6d 40 f9 52 02 62 c1 65 40 f9 5a 03 49 83 c0 08 49 ff c9 75 d9 48 83 ea 04 7e 4a 4d 8b 10 49 8b 48 20 0f 18 09 0f 18 49 40 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 49 83 c0 08 48 ff ca 75 b6 48 83 c2 04 74 3f 4d 8b 10 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 49 83 c0 08 48 ff ca 75 c1 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 31 c0 e9 19 06 00 00 4c 89 0c 24 4c 89 54 24 08 48 89 44 24 28 48 89 4c 24 48 4c 8b 44 24 20 4f 8d 04 c8 4c 89 44 24 18 4c 8b 44 24 10 4f 8d 04 d0 4c 89 44 24 38 48 8b 44 24 50 48 8b 4c 24 40 45 31 db 48 81 fa 00 01 00 00 0f 8c 93 02 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 e1 ff 48 6f 61 04 62 e1 ff 48 6f 69 05 62 e1 ff 48 6f 71 06 62 e1 ff 48 6f 79 07 4c 8b 44 24 20 4c 8b 0c 24 4d 85 c9 74 47 4d 8b 10 4f 8d 14 5a 62 c1 7d 40 fd 02 62 c1 75 40 fd 4a 01 62 c1 6d 40 fd 52 02 62 c1 65 40 fd 5a 03 62 c1 5d 40 fd 62 04 62 c1 55 40 fd 6a 05 62 c1 4d 40 fd 72 06 62 c1 45 40 fd 7a 07 49 83 c0 08 49 ff c9 75 b9 4c 8b 44 24 10 4c 8b 4c 24 08 4d 85 c9 74 47 4d 8b 10 4f 8d 14 5a 62 c1 7d 40 f9 02 62 c1 75 40 f9 4a 01 62 c1 6d 40 f9 52 02 62 c1 65 40 f9 5a 03 62 c1 5d 40 f9 62 04 62 c1 55 40 f9 6a 05 62 c1 4d 40 f9 72 06 62 c1 45 40 f9 7a 07 49 83 c0 08 49 ff c9 75 b9 4c 8b 44 24 18 4c 8b 4c 24 28 4d 85 c9 0f 84 9a 00 00 00 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 62 42 7d 48 20 42 04 62 42 7d 48 20 4a 05 62 81 5d 40 fd e0 62 81 55 40 fd e9 62 42 7d 48 20 42 06 62 42 7d 48 20 4a 07 62 81 4d 40 fd f0 62 81 45 40 fd f9 41 0f 18 8a 00 01 00 00 41 0f 18 8a 40 01 00 00 41 0f 18 8a 80 01 00 00 41 0f 18 8a c0 01 00 00 49 83 c0 08 49 ff c9 0f 85 66 ff ff ff 4c 8b 44 24 38 4c 8b 4c 24 48 4d 85 c9 0f 84 9a 00 00 00 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 62 42 7d 48 20 42 04 62 42 7d 48 20 4a 05 62 81 5d 40 f9 e0 62 81 55 40 f9 e9 62 42 7d 48 20 42 06 62 42 7d 48 20 4a 07 62 81 4d 40 f9 f0 62 81 45 40 f9 f9 41 0f 18 8a 00 01 00 00 41 0f 18 8a 40 01 00 00 41 0f 18 8a 80 01 00 00 41 0f 18 8a c0 01 00 00 49 83 c0 08 49 ff c9 0f 85 66 ff ff ff 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 62 e1 ff 48 7f 60 04 62 e1 ff 48 7f 68 05 62 e1 ff 48 7f 70 06 62 e1 ff 48 7f 78 07 48 05 00 02 00 00 48 81 c1 00 02 00 00 49 81 c3 00 01 00 00 48 81 ea 00 01 00 00 e9 60 fd ff ff 48 81 fa 80 00 00 00 0f 8c 6b 01 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 4c 8b 44 24 20 4c 8b 0c 24 4d 85 c9 74 2b 4d 8b 10 4f 8d 14 5a 62 c1 7d 40 fd 02 62 c1 75 40 fd 4a 01 62 c1 6d 40 fd 52 02 62 c1 65 40 fd 5a 03 49 83 c0 08 49 ff c9 75 d5 4c 8b 44 24 10 4c 8b 4c 24 08 4d 85 c9 74 2b 4d 8b 10 4f 8d 14 5a 62 c1 7d 40 f9 02 62 c1 75 40 f9 4a 01 62 c1 6d 40 f9 52 02 62 c1 65 40 f9 5a 03 49 83 c0 08 49 ff c9 75 d5 4c 8b 44 24 18 4c 8b 4c 24 28 4d 85 c9 74 42 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 49 83 c0 08 49 ff c9 75 be 4c 8b 44 24 38 4c 8b 4c 24 48 4d 85 c9 74 42 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 49 83 c0 08 49 ff c9 75 be 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c3 80 00 00 00 48 81 ea 80 00 00 00 e9 88 fe ff ff 48 83 fa 40 0f 8c f9 00 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 4c 8b 44 24 20 4c 8b 0c 24 4d 85 c9 74 1d 4d 8b 10 4f 8d 14 5a 62 c1 7d 40 fd 02 62 c1 75 40 fd 4a 01 49 83 c0 08 49 ff c9 75 e3 4c 8b 44 24 10 4c 8b 4c 24 08 4d 85 c9 74 1d 4d 8b 10 4f 8d 14 5a 62 c1 7d 40 f9 02 62 c1 75 40 f9 4a 01 49 83 c0 08 49 ff c9 75 e3 4c 8b 44 24 18 4c 8b 4c 24 28 4d 85 c9 74 28 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 49 83 c0 08 49 ff c9 75 d8 4c 8b 44 24 38 4c 8b 4c 24 48 4d 85 c9 74 28 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 49 83 c0 08 49 ff c9 75 d8 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 83 c3 40 48 83 ea 40 e9 fd fe ff ff 48 85 d2 0f 84 ae 00 00 00 48 89 54 24 30 44 0f b7 09 4c 8b 44 24 20 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 54 24 08 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 18 4c 8b 54 24 28 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 38 4c 8b 54 24 48 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 30 0f 85 57 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60'
        if instruction=='avx512bw' then Y.simd_call_x64('satir_karma_avx512bw',satir_karma_avx512bw,e,96);return end
        local fallback=label();wide_done=label()
        H.x64_cpu_dal(16,fallback)
        Y.simd_call_x64('satir_karma_avx512bw',satir_karma_avx512bw,e,96);jump(wide_done);mark(fallback)
      end
      if not arm and instruction=='auto' then
        local fallback,fallback2,done=label(),label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        H.x64_cpu_dal(2,fallback2)
        instruction='avx';generate(e);instruction='auto';jump(done);mark(fallback2)
        instruction='sse2';generate(e);instruction='auto';mark(done)
        if wide_done then mark(wide_done) end;return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512') then
        local satir_karma_avx2='4c 8b 04 24 48 8b 54 24 30 48 85 d2 0f 8c ea 06 00 00 4d 8b 48 10 4d 85 c9 0f 8c dd 06 00 00 4d 8b 50 18 4d 85 d2 0f 8c d0 06 00 00 49 8b 00 4c 29 c8 0f 8c c4 06 00 00 49 8b 48 08 4c 29 d1 0f 8c b7 06 00 00 48 81 fa 80 00 00 00 0f 85 24 03 00 00 48 89 44 24 28 48 89 4c 24 48 4c 89 54 24 08 48 83 ec 40 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 48 8b 84 24 90 00 00 00 48 8b 8c 24 80 00 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 60 4d 85 c9 74 47 4d 8b 10 c4 c1 7d fd 02 c4 c1 75 fd 4a 20 c4 c1 6d fd 52 40 c4 c1 65 fd 5a 60 c4 c1 5d fd a2 80 00 00 00 c4 c1 55 fd aa a0 00 00 00 c4 c1 4d fd b2 c0 00 00 00 c4 c1 45 fd ba e0 00 00 00 49 83 c0 08 49 ff c9 75 b9 4c 8b 4c 24 68 49 83 e9 04 7e 68 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 49 83 c0 08 49 ff c9 75 98 49 83 c1 04 74 5b 4d 8b 10 c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 49 83 c0 08 49 ff c9 75 a5 4c 8b 44 24 50 4c 8b 4c 24 48 4d 85 c9 74 47 4d 8b 10 c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 c4 c1 5d f9 a2 80 00 00 00 c4 c1 55 f9 aa a0 00 00 00 c4 c1 4d f9 b2 c0 00 00 00 c4 c1 45 f9 ba e0 00 00 00 49 83 c0 08 49 ff c9 75 b9 4c 8b 8c 24 88 00 00 00 49 83 e9 04 7e 70 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 49 83 c0 08 49 ff c9 75 90 49 83 c1 04 74 63 4d 8b 10 c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 49 83 c0 08 49 ff c9 75 9d c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 48 83 c4 40 31 c0 e9 8d 03 00 00 4c 89 0c 24 4c 89 54 24 08 48 89 44 24 28 48 89 4c 24 48 4c 8b 44 24 20 4f 8d 04 c8 4c 89 44 24 18 4c 8b 44 24 10 4f 8d 04 d0 4c 89 44 24 38 48 8b 44 24 50 48 8b 4c 24 40 45 31 db 48 81 fa 80 00 00 00 0f 8c 82 02 00 00 48 83 ec 40 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 48 81 fa 80 00 00 00 0f 8c 3f 02 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 60 4c 8b 4c 24 40 4d 85 c9 74 4b 4d 8b 10 4f 8d 14 5a c4 c1 7d fd 02 c4 c1 75 fd 4a 20 c4 c1 6d fd 52 40 c4 c1 65 fd 5a 60 c4 c1 5d fd a2 80 00 00 00 c4 c1 55 fd aa a0 00 00 00 c4 c1 4d fd b2 c0 00 00 00 c4 c1 45 fd ba e0 00 00 00 49 83 c0 08 49 ff c9 75 b5 4c 8b 44 24 50 4c 8b 4c 24 48 4d 85 c9 74 4b 4d 8b 10 4f 8d 14 5a c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 c4 c1 5d f9 a2 80 00 00 00 c4 c1 55 f9 aa a0 00 00 00 c4 c1 4d f9 b2 c0 00 00 00 c4 c1 45 f9 ba e0 00 00 00 49 83 c0 08 49 ff c9 75 b5 4c 8b 44 24 58 4c 8b 4c 24 68 4d 85 c9 74 6e 4d 8b 10 4d 01 da c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 41 0f 18 8a 80 00 00 00 41 0f 18 8a c0 00 00 00 49 83 c0 08 49 ff c9 75 92 4c 8b 44 24 78 4c 8b 8c 24 88 00 00 00 4d 85 c9 74 76 4d 8b 10 4d 01 da c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 41 0f 18 8a 80 00 00 00 41 0f 18 8a c0 00 00 00 49 83 c0 08 49 ff c9 75 8a c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c3 80 00 00 00 48 81 ea 80 00 00 00 e9 b4 fd ff ff c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 48 83 c4 40 48 85 d2 0f 84 ae 00 00 00 48 89 54 24 30 44 0f b7 09 4c 8b 44 24 20 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 54 24 08 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 18 4c 8b 54 24 28 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 38 4c 8b 54 24 48 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 30 0f 85 57 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60'
        if not windows then satir_karma_avx2='4c 8b 04 24 48 8b 54 24 30 48 85 d2 0f 8c 71 06 00 00 4d 8b 48 10 4d 85 c9 0f 8c 64 06 00 00 4d 8b 50 18 4d 85 d2 0f 8c 57 06 00 00 49 8b 00 4c 29 c8 0f 8c 4b 06 00 00 49 8b 48 08 4c 29 d1 0f 8c 3e 06 00 00 48 81 fa 80 00 00 00 0f 85 e5 02 00 00 48 89 44 24 28 48 89 4c 24 48 4c 89 54 24 08 48 8b 44 24 50 48 8b 4c 24 40 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 20 4d 85 c9 74 47 4d 8b 10 c4 c1 7d fd 02 c4 c1 75 fd 4a 20 c4 c1 6d fd 52 40 c4 c1 65 fd 5a 60 c4 c1 5d fd a2 80 00 00 00 c4 c1 55 fd aa a0 00 00 00 c4 c1 4d fd b2 c0 00 00 00 c4 c1 45 fd ba e0 00 00 00 49 83 c0 08 49 ff c9 75 b9 4c 8b 4c 24 28 49 83 e9 04 7e 68 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 49 83 c0 08 49 ff c9 75 98 49 83 c1 04 74 5b 4d 8b 10 c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 49 83 c0 08 49 ff c9 75 a5 4c 8b 44 24 10 4c 8b 4c 24 08 4d 85 c9 74 47 4d 8b 10 c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 c4 c1 5d f9 a2 80 00 00 00 c4 c1 55 f9 aa a0 00 00 00 c4 c1 4d f9 b2 c0 00 00 00 c4 c1 45 f9 ba e0 00 00 00 49 83 c0 08 49 ff c9 75 b9 4c 8b 4c 24 48 49 83 e9 04 7e 70 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 49 83 c0 08 49 ff c9 75 90 49 83 c1 04 74 63 4d 8b 10 c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 49 83 c0 08 49 ff c9 75 9d c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 31 c0 e9 53 03 00 00 4c 89 0c 24 4c 89 54 24 08 48 89 44 24 28 48 89 4c 24 48 4c 8b 44 24 20 4f 8d 04 c8 4c 89 44 24 18 4c 8b 44 24 10 4f 8d 04 d0 4c 89 44 24 38 48 8b 44 24 50 48 8b 4c 24 40 45 31 db 48 81 fa 80 00 00 00 0f 8c 48 02 00 00 48 81 fa 80 00 00 00 0f 8c 3b 02 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 20 4c 8b 0c 24 4d 85 c9 74 4b 4d 8b 10 4f 8d 14 5a c4 c1 7d fd 02 c4 c1 75 fd 4a 20 c4 c1 6d fd 52 40 c4 c1 65 fd 5a 60 c4 c1 5d fd a2 80 00 00 00 c4 c1 55 fd aa a0 00 00 00 c4 c1 4d fd b2 c0 00 00 00 c4 c1 45 fd ba e0 00 00 00 49 83 c0 08 49 ff c9 75 b5 4c 8b 44 24 10 4c 8b 4c 24 08 4d 85 c9 74 4b 4d 8b 10 4f 8d 14 5a c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 c4 c1 5d f9 a2 80 00 00 00 c4 c1 55 f9 aa a0 00 00 00 c4 c1 4d f9 b2 c0 00 00 00 c4 c1 45 f9 ba e0 00 00 00 49 83 c0 08 49 ff c9 75 b5 4c 8b 44 24 18 4c 8b 4c 24 28 4d 85 c9 74 6e 4d 8b 10 4d 01 da c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 41 0f 18 8a 80 00 00 00 41 0f 18 8a c0 00 00 00 49 83 c0 08 49 ff c9 75 92 4c 8b 44 24 38 4c 8b 4c 24 48 4d 85 c9 74 76 4d 8b 10 4d 01 da c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 41 0f 18 8a 80 00 00 00 41 0f 18 8a c0 00 00 00 49 83 c0 08 49 ff c9 75 8a c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c3 80 00 00 00 48 81 ea 80 00 00 00 e9 b8 fd ff ff 48 85 d2 0f 84 ae 00 00 00 48 89 54 24 30 44 0f b7 09 4c 8b 44 24 20 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 54 24 08 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 18 4c 8b 54 24 28 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 38 4c 8b 54 24 48 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 30 0f 85 57 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60' end
        Y.simd_call_x64('satir_karma_avx2',satir_karma_avx2,e,96);if wide_done then mark(wide_done) end;return
      end
      if not arm and instruction=='avx' then
        local satir_karma_avx='4c 8b 04 24 48 8b 54 24 30 48 85 d2 0f 8c 67 03 00 00 4d 8b 48 10 4d 85 c9 0f 8c 5a 03 00 00 4d 8b 50 18 4d 85 d2 0f 8c 4d 03 00 00 49 8b 00 4c 29 c8 0f 8c 41 03 00 00 49 8b 48 08 4c 29 d1 0f 8c 34 03 00 00 4c 89 0c 24 4c 89 54 24 08 48 89 44 24 28 48 89 4c 24 48 4c 8b 44 24 20 4f 8d 04 c8 4c 89 44 24 18 4c 8b 44 24 10 4f 8d 04 d0 4c 89 44 24 38 48 8b 44 24 50 48 8b 4c 24 40 45 31 db 48 83 fa 40 0f 8c 33 02 00 00 48 83 ec 40 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 48 83 fa 40 0f 8c f3 01 00 00 c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 51 20 c5 fa 6f 59 30 c5 fa 6f 61 40 c5 fa 6f 69 50 c5 fa 6f 71 60 c5 fa 6f 79 70 4c 8b 44 24 60 4c 8b 4c 24 40 4d 85 c9 74 3f 4d 8b 10 4f 8d 14 5a c4 c1 79 fd 02 c4 c1 71 fd 4a 10 c4 c1 69 fd 52 20 c4 c1 61 fd 5a 30 c4 c1 59 fd 62 40 c4 c1 51 fd 6a 50 c4 c1 49 fd 72 60 c4 c1 41 fd 7a 70 49 83 c0 08 49 ff c9 75 c1 4c 8b 44 24 50 4c 8b 4c 24 48 4d 85 c9 74 3f 4d 8b 10 4f 8d 14 5a c4 c1 79 f9 02 c4 c1 71 f9 4a 10 c4 c1 69 f9 52 20 c4 c1 61 f9 5a 30 c4 c1 59 f9 62 40 c4 c1 51 f9 6a 50 c4 c1 49 f9 72 60 c4 c1 41 f9 7a 70 49 83 c0 08 49 ff c9 75 c1 4c 8b 44 24 58 4c 8b 4c 24 68 4d 85 c9 74 63 4d 8b 10 4d 01 da c4 42 79 20 02 c4 42 79 20 4a 08 c5 b9 fd c0 c5 b1 fd c9 c4 42 79 20 42 10 c4 42 79 20 4a 18 c5 b9 fd d2 c5 b1 fd db c4 42 79 20 42 20 c4 42 79 20 4a 28 c5 b9 fd e4 c5 b1 fd ed c4 42 79 20 42 30 c4 42 79 20 4a 38 c5 b9 fd f6 c5 b1 fd ff 41 0f 18 4a 40 49 83 c0 08 49 ff c9 75 9d 4c 8b 44 24 78 4c 8b 8c 24 88 00 00 00 4d 85 c9 74 6b 4d 8b 10 4d 01 da c4 42 79 20 02 c4 42 79 20 4a 08 c4 c1 79 f9 c0 c4 c1 71 f9 c9 c4 42 79 20 42 10 c4 42 79 20 4a 18 c4 c1 69 f9 d0 c4 c1 61 f9 d9 c4 42 79 20 42 20 c4 42 79 20 4a 28 c4 c1 59 f9 e0 c4 c1 51 f9 e9 c4 42 79 20 42 30 c4 42 79 20 4a 38 c4 c1 49 f9 f0 c4 c1 41 f9 f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 75 95 c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 c5 fa 7f 60 40 c5 fa 7f 68 50 c5 fa 7f 70 60 c5 fa 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 83 c3 40 48 83 ea 40 e9 03 fe ff ff c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 48 83 c4 40 48 85 d2 0f 84 ae 00 00 00 48 89 54 24 30 44 0f b7 09 4c 8b 44 24 20 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 54 24 08 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 18 4c 8b 54 24 28 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 38 4c 8b 54 24 48 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 30 0f 85 57 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60'
        if not windows then satir_karma_avx='4c 8b 04 24 48 8b 54 24 30 48 85 d2 0f 8c 2d 03 00 00 4d 8b 48 10 4d 85 c9 0f 8c 20 03 00 00 4d 8b 50 18 4d 85 d2 0f 8c 13 03 00 00 49 8b 00 4c 29 c8 0f 8c 07 03 00 00 49 8b 48 08 4c 29 d1 0f 8c fa 02 00 00 4c 89 0c 24 4c 89 54 24 08 48 89 44 24 28 48 89 4c 24 48 4c 8b 44 24 20 4f 8d 04 c8 4c 89 44 24 18 4c 8b 44 24 10 4f 8d 04 d0 4c 89 44 24 38 48 8b 44 24 50 48 8b 4c 24 40 45 31 db 48 83 fa 40 0f 8c f9 01 00 00 48 83 fa 40 0f 8c ef 01 00 00 c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 51 20 c5 fa 6f 59 30 c5 fa 6f 61 40 c5 fa 6f 69 50 c5 fa 6f 71 60 c5 fa 6f 79 70 4c 8b 44 24 20 4c 8b 0c 24 4d 85 c9 74 3f 4d 8b 10 4f 8d 14 5a c4 c1 79 fd 02 c4 c1 71 fd 4a 10 c4 c1 69 fd 52 20 c4 c1 61 fd 5a 30 c4 c1 59 fd 62 40 c4 c1 51 fd 6a 50 c4 c1 49 fd 72 60 c4 c1 41 fd 7a 70 49 83 c0 08 49 ff c9 75 c1 4c 8b 44 24 10 4c 8b 4c 24 08 4d 85 c9 74 3f 4d 8b 10 4f 8d 14 5a c4 c1 79 f9 02 c4 c1 71 f9 4a 10 c4 c1 69 f9 52 20 c4 c1 61 f9 5a 30 c4 c1 59 f9 62 40 c4 c1 51 f9 6a 50 c4 c1 49 f9 72 60 c4 c1 41 f9 7a 70 49 83 c0 08 49 ff c9 75 c1 4c 8b 44 24 18 4c 8b 4c 24 28 4d 85 c9 74 63 4d 8b 10 4d 01 da c4 42 79 20 02 c4 42 79 20 4a 08 c5 b9 fd c0 c5 b1 fd c9 c4 42 79 20 42 10 c4 42 79 20 4a 18 c5 b9 fd d2 c5 b1 fd db c4 42 79 20 42 20 c4 42 79 20 4a 28 c5 b9 fd e4 c5 b1 fd ed c4 42 79 20 42 30 c4 42 79 20 4a 38 c5 b9 fd f6 c5 b1 fd ff 41 0f 18 4a 40 49 83 c0 08 49 ff c9 75 9d 4c 8b 44 24 38 4c 8b 4c 24 48 4d 85 c9 74 6b 4d 8b 10 4d 01 da c4 42 79 20 02 c4 42 79 20 4a 08 c4 c1 79 f9 c0 c4 c1 71 f9 c9 c4 42 79 20 42 10 c4 42 79 20 4a 18 c4 c1 69 f9 d0 c4 c1 61 f9 d9 c4 42 79 20 42 20 c4 42 79 20 4a 28 c4 c1 59 f9 e0 c4 c1 51 f9 e9 c4 42 79 20 42 30 c4 42 79 20 4a 38 c4 c1 49 f9 f0 c4 c1 41 f9 f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 75 95 c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 c5 fa 7f 60 40 c5 fa 7f 68 50 c5 fa 7f 70 60 c5 fa 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 83 c3 40 48 83 ea 40 e9 07 fe ff ff 48 85 d2 0f 84 ae 00 00 00 48 89 54 24 30 44 0f b7 09 4c 8b 44 24 20 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 54 24 08 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 18 4c 8b 54 24 28 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 38 4c 8b 54 24 48 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 30 0f 85 57 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60' end
        Y.simd_call_x64('satir_karma_avx',satir_karma_avx,e,96);return
      end
      if not arm and instruction=='sse2' then
        local satir_karma_sse2='4c 8b 04 24 48 8b 54 24 30 48 85 d2 0f 8c 7b 04 00 00 4d 8b 48 10 4d 85 c9 0f 8c 6e 04 00 00 4d 8b 50 18 4d 85 d2 0f 8c 61 04 00 00 49 8b 00 4c 29 c8 0f 8c 55 04 00 00 49 8b 48 08 4c 29 d1 0f 8c 48 04 00 00 4c 89 0c 24 4c 89 54 24 08 48 89 44 24 28 48 89 4c 24 48 4c 8b 44 24 20 4f 8d 04 c8 4c 89 44 24 18 4c 8b 44 24 10 4f 8d 04 d0 4c 89 44 24 38 48 8b 44 24 50 48 8b 4c 24 40 45 31 db 48 83 fa 40 0f 8c 47 03 00 00 48 83 ec 40 f3 0f 7f 34 24 f3 0f 7f 7c 24 10 f3 44 0f 7f 44 24 20 f3 44 0f 7f 4c 24 30 48 83 fa 40 0f 8c 03 03 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 0f 6f 61 40 f3 0f 6f 69 50 f3 0f 6f 71 60 f3 0f 6f 79 70 4c 8b 44 24 60 4c 8b 4c 24 40 4d 85 c9 74 67 4d 8b 10 4f 8d 14 5a f3 45 0f 6f 02 66 41 0f fd c0 f3 45 0f 6f 42 10 66 41 0f fd c8 f3 45 0f 6f 42 20 66 41 0f fd d0 f3 45 0f 6f 42 30 66 41 0f fd d8 f3 45 0f 6f 42 40 66 41 0f fd e0 f3 45 0f 6f 42 50 66 41 0f fd e8 f3 45 0f 6f 42 60 66 41 0f fd f0 f3 45 0f 6f 42 70 66 41 0f fd f8 49 83 c0 08 49 ff c9 75 99 4c 8b 44 24 50 4c 8b 4c 24 48 4d 85 c9 74 67 4d 8b 10 4f 8d 14 5a f3 45 0f 6f 02 66 41 0f f9 c0 f3 45 0f 6f 42 10 66 41 0f f9 c8 f3 45 0f 6f 42 20 66 41 0f f9 d0 f3 45 0f 6f 42 30 66 41 0f f9 d8 f3 45 0f 6f 42 40 66 41 0f f9 e0 f3 45 0f 6f 42 50 66 41 0f f9 e8 f3 45 0f 6f 42 60 66 41 0f f9 f0 f3 45 0f 6f 42 70 66 41 0f f9 f8 49 83 c0 08 49 ff c9 75 99 4c 8b 44 24 58 4c 8b 4c 24 68 4d 85 c9 0f 84 c3 00 00 00 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd c0 66 41 0f fd c9 f3 45 0f 6f 42 10 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd d0 66 41 0f fd d9 f3 45 0f 6f 42 20 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd e0 66 41 0f fd e9 f3 45 0f 6f 42 30 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd f0 66 41 0f fd f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 0f 85 3d ff ff ff 4c 8b 44 24 78 4c 8b 8c 24 88 00 00 00 4d 85 c9 0f 84 c3 00 00 00 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 c0 66 41 0f f9 c9 f3 45 0f 6f 42 10 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 d0 66 41 0f f9 d9 f3 45 0f 6f 42 20 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 e0 66 41 0f f9 e9 f3 45 0f 6f 42 30 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 f0 66 41 0f f9 f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 0f 85 3d ff ff ff f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 f3 0f 7f 60 40 f3 0f 7f 68 50 f3 0f 7f 70 60 f3 0f 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 83 c3 40 48 83 ea 40 e9 f3 fc ff ff f3 0f 6f 34 24 f3 0f 6f 7c 24 10 f3 44 0f 6f 44 24 20 f3 44 0f 6f 4c 24 30 48 83 c4 40 48 85 d2 0f 84 ae 00 00 00 48 89 54 24 30 44 0f b7 09 4c 8b 44 24 20 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 54 24 08 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 18 4c 8b 54 24 28 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 38 4c 8b 54 24 48 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 30 0f 85 57 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 60'
        if not windows then satir_karma_sse2='4c 8b 04 24 48 8b 54 24 30 48 85 d2 0f 8c 3d 04 00 00 4d 8b 48 10 4d 85 c9 0f 8c 30 04 00 00 4d 8b 50 18 4d 85 d2 0f 8c 23 04 00 00 49 8b 00 4c 29 c8 0f 8c 17 04 00 00 49 8b 48 08 4c 29 d1 0f 8c 0a 04 00 00 4c 89 0c 24 4c 89 54 24 08 48 89 44 24 28 48 89 4c 24 48 4c 8b 44 24 20 4f 8d 04 c8 4c 89 44 24 18 4c 8b 44 24 10 4f 8d 04 d0 4c 89 44 24 38 48 8b 44 24 50 48 8b 4c 24 40 45 31 db 48 83 fa 40 0f 8c 09 03 00 00 48 83 fa 40 0f 8c ff 02 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 0f 6f 61 40 f3 0f 6f 69 50 f3 0f 6f 71 60 f3 0f 6f 79 70 4c 8b 44 24 20 4c 8b 0c 24 4d 85 c9 74 67 4d 8b 10 4f 8d 14 5a f3 45 0f 6f 02 66 41 0f fd c0 f3 45 0f 6f 42 10 66 41 0f fd c8 f3 45 0f 6f 42 20 66 41 0f fd d0 f3 45 0f 6f 42 30 66 41 0f fd d8 f3 45 0f 6f 42 40 66 41 0f fd e0 f3 45 0f 6f 42 50 66 41 0f fd e8 f3 45 0f 6f 42 60 66 41 0f fd f0 f3 45 0f 6f 42 70 66 41 0f fd f8 49 83 c0 08 49 ff c9 75 99 4c 8b 44 24 10 4c 8b 4c 24 08 4d 85 c9 74 67 4d 8b 10 4f 8d 14 5a f3 45 0f 6f 02 66 41 0f f9 c0 f3 45 0f 6f 42 10 66 41 0f f9 c8 f3 45 0f 6f 42 20 66 41 0f f9 d0 f3 45 0f 6f 42 30 66 41 0f f9 d8 f3 45 0f 6f 42 40 66 41 0f f9 e0 f3 45 0f 6f 42 50 66 41 0f f9 e8 f3 45 0f 6f 42 60 66 41 0f f9 f0 f3 45 0f 6f 42 70 66 41 0f f9 f8 49 83 c0 08 49 ff c9 75 99 4c 8b 44 24 18 4c 8b 4c 24 28 4d 85 c9 0f 84 c3 00 00 00 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd c0 66 41 0f fd c9 f3 45 0f 6f 42 10 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd d0 66 41 0f fd d9 f3 45 0f 6f 42 20 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd e0 66 41 0f fd e9 f3 45 0f 6f 42 30 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd f0 66 41 0f fd f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 0f 85 3d ff ff ff 4c 8b 44 24 38 4c 8b 4c 24 48 4d 85 c9 0f 84 c3 00 00 00 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 c0 66 41 0f f9 c9 f3 45 0f 6f 42 10 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 d0 66 41 0f f9 d9 f3 45 0f 6f 42 20 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 e0 66 41 0f f9 e9 f3 45 0f 6f 42 30 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 f0 66 41 0f f9 f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 0f 85 3d ff ff ff f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 f3 0f 7f 60 40 f3 0f 7f 68 50 f3 0f 7f 70 60 f3 0f 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 83 c3 40 48 83 ea 40 e9 f7 fc ff ff 48 85 d2 0f 84 ae 00 00 00 48 89 54 24 30 44 0f b7 09 4c 8b 44 24 20 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 54 24 08 4d 85 d2 74 14 49 8b 10 42 0f b7 14 5a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 18 4c 8b 54 24 28 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 38 4c 8b 54 24 48 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 30 0f 85 57 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 60' end
        Y.simd_call_x64('satir_karma_sse2',satir_karma_sse2,e,96);return
      end
      generate({'call','__t_satırlar_karma_düz',e[3],type='i64'});return
    end
    if special=='satır_topla_çıkar_i8_i16' then

      if arm and instruction=='neon' then
        if not e.yb_hazir then
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        local satir_i8_neon='5f 00 00 f1 ab 4c 00 54 9f 00 00 f1 6b 4c 00 54 df 00 00 f1 2b 4c 00 54 5f 00 04 f1 e0 14 00 54 5f 00 02 f1 61 3e 00 54 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad 84 18 00 f1 eb 05 00 54 6a 2c c1 a8 6c 34 41 a9 80 01 80 f9 a0 01 80 f9 40 05 40 ad 64 15 40 ad 42 0d 41 ad 66 1d 41 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 10 12 24 0e 31 12 24 4e 52 12 25 0e 73 12 25 4e 94 12 26 0e b5 12 26 4e d6 12 27 0e f7 12 27 4e 40 05 42 ad 64 15 42 ad 42 0d 43 ad 66 1d 43 ad 18 13 20 0e 39 13 20 4e 5a 13 21 0e 7b 13 21 4e 9c 13 22 0e bd 13 22 4e de 13 23 0e ff 13 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e 84 08 00 f1 6a fa ff 54 84 18 00 b1 04 03 00 b4 6a 84 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e 84 04 00 f1 41 fd ff 54 c6 18 00 f1 eb 05 00 54 aa 2c c1 a8 ac 34 41 a9 80 01 80 f9 a0 01 80 f9 40 05 40 ad 64 15 40 ad 42 0d 41 ad 66 1d 41 ad 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 10 32 24 0e 31 32 24 4e 52 32 25 0e 73 32 25 4e 94 32 26 0e b5 32 26 4e d6 32 27 0e f7 32 27 4e 40 05 42 ad 64 15 42 ad 42 0d 43 ad 66 1d 43 ad 18 33 20 0e 39 33 20 4e 5a 33 21 0e 7b 33 21 4e 9c 33 22 0e bd 33 22 4e de 33 23 0e ff 33 23 4e 18 33 24 0e 39 33 24 4e 5a 33 25 0e 7b 33 25 4e 9c 33 26 0e bd 33 26 4e de 33 27 0e ff 33 27 4e c6 08 00 f1 6a fa ff 54 c6 18 00 b1 06 03 00 b4 aa 84 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 18 33 24 0e 39 33 24 4e 5a 33 25 0e 7b 33 25 4e 9c 33 26 0e bd 33 26 4e de 33 27 0e ff 33 27 4e c6 04 00 f1 41 fd ff 54 10 44 00 ad 12 4c 01 ad 14 54 02 ad 16 5c 03 ad 18 64 04 ad 1a 6c 05 ad 1c 74 06 ad 1e 7c 07 ad 00 00 80 d2 ba 01 00 14 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad e8 03 03 aa e9 03 04 aa 29 19 00 f1 eb 05 00 54 0a 2d c1 a8 0c 35 41 a9 80 01 80 f9 a0 01 80 f9 40 05 40 ad 64 15 40 ad 42 0d 41 ad 66 1d 41 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 10 12 24 0e 31 12 24 4e 52 12 25 0e 73 12 25 4e 94 12 26 0e b5 12 26 4e d6 12 27 0e f7 12 27 4e 40 05 42 ad 64 15 42 ad 42 0d 43 ad 66 1d 43 ad 18 13 20 0e 39 13 20 4e 5a 13 21 0e 7b 13 21 4e 9c 13 22 0e bd 13 22 4e de 13 23 0e ff 13 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e 29 09 00 f1 6a fa ff 54 29 19 00 b1 09 03 00 b4 0a 85 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e 29 05 00 f1 41 fd ff 54 e8 03 05 aa e9 03 06 aa 29 19 00 f1 eb 05 00 54 0a 2d c1 a8 0c 35 41 a9 80 01 80 f9 a0 01 80 f9 40 05 40 ad 64 15 40 ad 42 0d 41 ad 66 1d 41 ad 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 10 32 24 0e 31 32 24 4e 52 32 25 0e 73 32 25 4e 94 32 26 0e b5 32 26 4e d6 32 27 0e f7 32 27 4e 40 05 42 ad 64 15 42 ad 42 0d 43 ad 66 1d 43 ad 18 33 20 0e 39 33 20 4e 5a 33 21 0e 7b 33 21 4e 9c 33 22 0e bd 33 22 4e de 33 23 0e ff 33 23 4e 18 33 24 0e 39 33 24 4e 5a 33 25 0e 7b 33 25 4e 9c 33 26 0e bd 33 26 4e de 33 27 0e ff 33 27 4e 29 09 00 f1 6a fa ff 54 29 19 00 b1 09 03 00 b4 0a 85 40 f8 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 18 33 24 0e 39 33 24 4e 5a 33 25 0e 7b 33 25 4e 9c 33 26 0e bd 33 26 4e de 33 27 0e ff 33 27 4e 29 05 00 f1 41 fd ff 54 10 44 00 ad 12 4c 01 ad 14 54 02 ad 16 5c 03 ad 18 64 04 ad 1a 6c 05 ad 1c 74 06 ad 1e 7c 07 ad 30 44 48 ad 32 4c 49 ad 34 54 4a ad 36 5c 4b ad 38 64 4c ad 3a 6c 4d ad 3c 74 4e ad 3e 7c 4f ad e8 03 03 aa e9 03 04 aa 29 19 00 f1 eb 05 00 54 0a 2d c1 a8 0c 35 41 a9 80 41 80 f9 a0 41 80 f9 40 05 44 ad 64 15 44 ad 42 0d 45 ad 66 1d 45 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 10 12 24 0e 31 12 24 4e 52 12 25 0e 73 12 25 4e 94 12 26 0e b5 12 26 4e d6 12 27 0e f7 12 27 4e 40 05 46 ad 64 15 46 ad 42 0d 47 ad 66 1d 47 ad 18 13 20 0e 39 13 20 4e 5a 13 21 0e 7b 13 21 4e 9c 13 22 0e bd 13 22 4e de 13 23 0e ff 13 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e 29 09 00 f1 6a fa ff 54 29 19 00 b1 09 03 00 b4 0a 85 40 f8 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e 29 05 00 f1 41 fd ff 54 e8 03 05 aa e9 03 06 aa 29 19 00 f1 eb 05 00 54 0a 2d c1 a8 0c 35 41 a9 80 41 80 f9 a0 41 80 f9 40 05 44 ad 64 15 44 ad 42 0d 45 ad 66 1d 45 ad 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 10 32 24 0e 31 32 24 4e 52 32 25 0e 73 32 25 4e 94 32 26 0e b5 32 26 4e d6 32 27 0e f7 32 27 4e 40 05 46 ad 64 15 46 ad 42 0d 47 ad 66 1d 47 ad 18 33 20 0e 39 33 20 4e 5a 33 21 0e 7b 33 21 4e 9c 33 22 0e bd 33 22 4e de 33 23 0e ff 33 23 4e 18 33 24 0e 39 33 24 4e 5a 33 25 0e 7b 33 25 4e 9c 33 26 0e bd 33 26 4e de 33 27 0e ff 33 27 4e 29 09 00 f1 6a fa ff 54 29 19 00 b1 09 03 00 b4 0a 85 40 f8 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 18 33 24 0e 39 33 24 4e 5a 33 25 0e 7b 33 25 4e 9c 33 26 0e bd 33 26 4e de 33 27 0e ff 33 27 4e 29 05 00 f1 41 fd ff 54 10 44 08 ad 12 4c 09 ad 14 54 0a ad 16 5c 0b ad 18 64 0c ad 1a 6c 0d ad 1c 74 0e ad 1e 7c 0f ad 00 00 80 d2 6c 00 00 14 07 00 80 d2 5f 00 02 f1 0b 0a 00 54 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad e8 03 03 aa e9 03 04 aa 69 03 00 b4 0a 85 40 f8 4a 01 07 8b 40 05 40 ad 42 0d 41 ad 40 41 80 f9 40 61 80 f9 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 40 05 42 ad 42 0d 43 ad 18 13 20 0e 39 13 20 4e 5a 13 21 0e 7b 13 21 4e 9c 13 22 0e bd 13 22 4e de 13 23 0e ff 13 23 4e 29 05 00 f1 e1 fc ff 54 e8 03 05 aa e9 03 06 aa 69 03 00 b4 0a 85 40 f8 4a 01 07 8b 40 05 40 ad 42 0d 41 ad 40 41 80 f9 40 61 80 f9 10 32 20 0e 31 32 20 4e 52 32 21 0e 73 32 21 4e 94 32 22 0e b5 32 22 4e d6 32 23 0e f7 32 23 4e 40 05 42 ad 42 0d 43 ad 18 33 20 0e 39 33 20 4e 5a 33 21 0e 7b 33 21 4e 9c 33 22 0e bd 33 22 4e de 33 23 0e ff 33 23 4e 29 05 00 f1 e1 fc ff 54 10 44 00 ad 12 4c 01 ad 14 54 02 ad 16 5c 03 ad 18 64 04 ad 1a 6c 05 ad 1c 74 06 ad 1e 7c 07 ad 00 00 04 91 21 00 04 91 e7 00 02 91 42 00 02 d1 b0 ff ff 17 c2 02 00 b4 2b 24 40 78 e8 03 03 aa e9 03 04 aa c9 00 00 b4 0a 85 40 f8 4c 69 e7 38 6b 01 0c 0b 29 05 00 f1 81 ff ff 54 e8 03 05 aa e9 03 06 aa c9 00 00 b4 0a 85 40 f8 4c 69 e7 38 6b 01 0c 4b 29 05 00 f1 81 ff ff 54 0b 24 00 78 e7 04 00 91 42 04 00 d1 eb ff ff 17 00 00 80 d2 02 00 00 14 00 00 80 92'
        Y.simd_call_arm('satir_i8_neon',satir_i8_neon);return
      end
      local wide_done
      if not arm and (instruction=='avx512bw' or (instruction=='auto' and Y.avx512_auto)) then

        local satir_i8_avx512bw='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c 7e 08 00 00 48 83 7c 24 20 00 0f 8c 72 08 00 00 48 83 3c 24 00 0f 8c 67 08 00 00 48 81 fa 00 01 00 00 0f 84 89 01 00 00 48 81 fa 80 00 00 00 0f 85 30 04 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 4c 8b 44 24 30 4c 8b 4c 24 20 49 83 e9 04 7e 4c 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 49 83 c0 08 49 ff c9 75 b4 49 83 c1 04 74 3f 4d 8b 10 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 49 83 c0 08 49 ff c9 75 c1 4c 8b 44 24 10 4c 8b 0c 24 49 83 e9 04 7e 4c 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 49 83 c0 08 49 ff c9 75 b4 49 83 c1 04 74 3f 4d 8b 10 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 49 83 c0 08 49 ff c9 75 c1 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 e9 cd 06 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 e1 ff 48 6f 61 04 62 e1 ff 48 6f 69 05 62 e1 ff 48 6f 71 06 62 e1 ff 48 6f 79 07 4c 8b 44 24 30 4c 8b 4c 24 20 49 83 e9 04 0f 8e 94 00 00 00 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 41 0f 18 8b 80 00 00 00 41 0f 18 8b c0 00 00 00 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 62 42 7d 48 20 42 04 62 42 7d 48 20 4a 05 62 81 5d 40 fd e0 62 81 55 40 fd e9 62 42 7d 48 20 42 06 62 42 7d 48 20 4a 07 62 81 4d 40 fd f0 62 81 45 40 fd f9 49 83 c0 08 49 ff c9 0f 85 6c ff ff ff 49 83 c1 04 74 73 4d 8b 10 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 62 42 7d 48 20 42 04 62 42 7d 48 20 4a 05 62 81 5d 40 fd e0 62 81 55 40 fd e9 62 42 7d 48 20 42 06 62 42 7d 48 20 4a 07 62 81 4d 40 fd f0 62 81 45 40 fd f9 49 83 c0 08 49 ff c9 75 8d 4c 8b 44 24 10 4c 8b 0c 24 49 83 e9 04 0f 8e 94 00 00 00 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 41 0f 18 8b 80 00 00 00 41 0f 18 8b c0 00 00 00 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 62 42 7d 48 20 42 04 62 42 7d 48 20 4a 05 62 81 5d 40 f9 e0 62 81 55 40 f9 e9 62 42 7d 48 20 42 06 62 42 7d 48 20 4a 07 62 81 4d 40 f9 f0 62 81 45 40 f9 f9 49 83 c0 08 49 ff c9 0f 85 6c ff ff ff 49 83 c1 04 74 73 4d 8b 10 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 62 42 7d 48 20 42 04 62 42 7d 48 20 4a 05 62 81 5d 40 f9 e0 62 81 55 40 f9 e9 62 42 7d 48 20 42 06 62 42 7d 48 20 4a 07 62 81 4d 40 f9 f0 62 81 45 40 f9 f9 49 83 c0 08 49 ff c9 75 8d 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 62 e1 ff 48 7f 60 04 62 e1 ff 48 7f 68 05 62 e1 ff 48 7f 70 06 62 e1 ff 48 7f 78 07 e9 19 04 00 00 45 31 db 48 81 fa 00 01 00 00 0f 8c e7 01 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 e1 ff 48 6f 61 04 62 e1 ff 48 6f 69 05 62 e1 ff 48 6f 71 06 62 e1 ff 48 6f 79 07 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 0f 84 9a 00 00 00 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 62 42 7d 48 20 42 04 62 42 7d 48 20 4a 05 62 81 5d 40 fd e0 62 81 55 40 fd e9 62 42 7d 48 20 42 06 62 42 7d 48 20 4a 07 62 81 4d 40 fd f0 62 81 45 40 fd f9 41 0f 18 8a 00 01 00 00 41 0f 18 8a 40 01 00 00 41 0f 18 8a 80 01 00 00 41 0f 18 8a c0 01 00 00 49 83 c0 08 49 ff c9 0f 85 66 ff ff ff 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 0f 84 9a 00 00 00 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 62 42 7d 48 20 42 04 62 42 7d 48 20 4a 05 62 81 5d 40 f9 e0 62 81 55 40 f9 e9 62 42 7d 48 20 42 06 62 42 7d 48 20 4a 07 62 81 4d 40 f9 f0 62 81 45 40 f9 f9 41 0f 18 8a 00 01 00 00 41 0f 18 8a 40 01 00 00 41 0f 18 8a 80 01 00 00 41 0f 18 8a c0 01 00 00 49 83 c0 08 49 ff c9 0f 85 66 ff ff ff 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 62 e1 ff 48 7f 60 04 62 e1 ff 48 7f 68 05 62 e1 ff 48 7f 70 06 62 e1 ff 48 7f 78 07 48 05 00 02 00 00 48 81 c1 00 02 00 00 49 81 c3 00 01 00 00 48 81 ea 00 01 00 00 e9 0c fe ff ff 48 81 fa 80 00 00 00 0f 8c f7 00 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 42 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 fd d0 62 81 65 40 fd d9 49 83 c0 08 49 ff c9 75 be 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 42 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 62 42 7d 48 20 42 02 62 42 7d 48 20 4a 03 62 81 6d 40 f9 d0 62 81 65 40 f9 d9 49 83 c0 08 49 ff c9 75 be 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c3 80 00 00 00 48 81 ea 80 00 00 00 e9 fc fe ff ff 48 83 fa 40 0f 8c ab 00 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 2d 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 75 d3 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 2d 4d 8b 10 4d 01 da 62 42 7d 48 20 02 62 42 7d 48 20 4a 01 62 81 7d 40 f9 c0 62 81 75 40 f9 c9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 75 d3 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 83 c3 40 48 83 ea 40 e9 4b ff ff ff 48 85 d2 74 64 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 40 75 a1 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70'
        if instruction=='avx512bw' then Y.simd_call_x64('satir_i8_avx512bw',satir_i8_avx512bw,e,112);return end
        local fallback=label();wide_done=label()
        H.x64_cpu_dal(16,fallback)
        Y.simd_call_x64('satir_i8_avx512bw',satir_i8_avx512bw,e,112);jump(wide_done);mark(fallback)
      end
      if not arm and instruction=='auto' then
        local fallback,fallback2,done=label(),label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        H.x64_cpu_dal(2,fallback2)
        instruction='avx';generate(e);instruction='auto';jump(done);mark(fallback2)
        instruction='sse2';generate(e);instruction='auto';mark(done)
        if wide_done then mark(wide_done) end;return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512') then

        local satir_i8_avx2='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c d1 04 00 00 48 83 7c 24 20 00 0f 8c c5 04 00 00 48 83 3c 24 00 0f 8c ba 04 00 00 48 81 fa 80 00 00 00 0f 85 65 02 00 00 48 83 ec 40 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 70 4c 8b 4c 24 60 49 83 e9 04 7e 68 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 49 83 c0 08 49 ff c9 75 98 49 83 c1 04 74 5b 4d 8b 10 c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 49 83 c0 08 49 ff c9 75 a5 4c 8b 44 24 50 4c 8b 4c 24 40 49 83 e9 04 7e 70 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 49 83 c0 08 49 ff c9 75 90 49 83 c1 04 74 63 4d 8b 10 c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 49 83 c0 08 49 ff c9 75 9d c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 48 83 c4 40 31 c0 e9 4f 02 00 00 45 31 db 48 81 fa 80 00 00 00 0f 8c cb 01 00 00 48 83 ec 40 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 48 81 fa 80 00 00 00 0f 8c 88 01 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 70 4c 8b 4c 24 60 4d 85 c9 74 6e 4d 8b 10 4d 01 da c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 41 0f 18 8a 80 00 00 00 41 0f 18 8a c0 00 00 00 49 83 c0 08 49 ff c9 75 92 4c 8b 44 24 50 4c 8b 4c 24 40 4d 85 c9 74 76 4d 8b 10 4d 01 da c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 41 0f 18 8a 80 00 00 00 41 0f 18 8a c0 00 00 00 49 83 c0 08 49 ff c9 75 8a c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c3 80 00 00 00 48 81 ea 80 00 00 00 e9 6b fe ff ff c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 48 83 c4 40 48 85 d2 74 64 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 40 75 a1 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70'
        if not windows then satir_i8_avx2='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c 63 04 00 00 48 83 7c 24 20 00 0f 8c 57 04 00 00 48 83 3c 24 00 0f 8c 4c 04 00 00 48 81 fa 80 00 00 00 0f 85 2e 02 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 30 4c 8b 4c 24 20 49 83 e9 04 7e 68 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 49 83 c0 08 49 ff c9 75 98 49 83 c1 04 74 5b 4d 8b 10 c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 49 83 c0 08 49 ff c9 75 a5 4c 8b 44 24 10 4c 8b 0c 24 49 83 e9 04 7e 70 4d 8b 10 4d 8b 58 20 41 0f 18 0b 41 0f 18 4b 40 c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 49 83 c0 08 49 ff c9 75 90 49 83 c1 04 74 63 4d 8b 10 c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 49 83 c0 08 49 ff c9 75 9d c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 31 c0 e9 18 02 00 00 45 31 db 48 81 fa 80 00 00 00 0f 8c 94 01 00 00 48 81 fa 80 00 00 00 0f 8c 87 01 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 6e 4d 8b 10 4d 01 da c4 42 7d 20 02 c4 42 7d 20 4a 10 c5 bd fd c0 c5 b5 fd c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c5 bd fd d2 c5 b5 fd db c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c5 bd fd e4 c5 b5 fd ed c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c5 bd fd f6 c5 b5 fd ff 41 0f 18 8a 80 00 00 00 41 0f 18 8a c0 00 00 00 49 83 c0 08 49 ff c9 75 92 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 76 4d 8b 10 4d 01 da c4 42 7d 20 02 c4 42 7d 20 4a 10 c4 c1 7d f9 c0 c4 c1 75 f9 c9 c4 42 7d 20 42 20 c4 42 7d 20 4a 30 c4 c1 6d f9 d0 c4 c1 65 f9 d9 c4 42 7d 20 42 40 c4 42 7d 20 4a 50 c4 c1 5d f9 e0 c4 c1 55 f9 e9 c4 42 7d 20 42 60 c4 42 7d 20 4a 70 c4 c1 4d f9 f0 c4 c1 45 f9 f9 41 0f 18 8a 80 00 00 00 41 0f 18 8a c0 00 00 00 49 83 c0 08 49 ff c9 75 8a c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c3 80 00 00 00 48 81 ea 80 00 00 00 e9 6c fe ff ff 48 85 d2 74 64 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 40 75 a1 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70' end
        Y.simd_call_x64('satir_i8_avx2',satir_i8_avx2,e,112);if wide_done then mark(wide_done) end;return
      end
      if not arm and instruction=='avx' then

        local satir_i8_avx='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c 25 02 00 00 48 83 7c 24 20 00 0f 8c 19 02 00 00 48 83 3c 24 00 0f 8c 0e 02 00 00 45 31 db 48 83 fa 40 0f 8c 94 01 00 00 48 83 ec 40 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 48 83 fa 40 0f 8c 54 01 00 00 c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 51 20 c5 fa 6f 59 30 c5 fa 6f 61 40 c5 fa 6f 69 50 c5 fa 6f 71 60 c5 fa 6f 79 70 4c 8b 44 24 70 4c 8b 4c 24 60 4d 85 c9 74 63 4d 8b 10 4d 01 da c4 42 79 20 02 c4 42 79 20 4a 08 c5 b9 fd c0 c5 b1 fd c9 c4 42 79 20 42 10 c4 42 79 20 4a 18 c5 b9 fd d2 c5 b1 fd db c4 42 79 20 42 20 c4 42 79 20 4a 28 c5 b9 fd e4 c5 b1 fd ed c4 42 79 20 42 30 c4 42 79 20 4a 38 c5 b9 fd f6 c5 b1 fd ff 41 0f 18 4a 40 49 83 c0 08 49 ff c9 75 9d 4c 8b 44 24 50 4c 8b 4c 24 40 4d 85 c9 74 6b 4d 8b 10 4d 01 da c4 42 79 20 02 c4 42 79 20 4a 08 c4 c1 79 f9 c0 c4 c1 71 f9 c9 c4 42 79 20 42 10 c4 42 79 20 4a 18 c4 c1 69 f9 d0 c4 c1 61 f9 d9 c4 42 79 20 42 20 c4 42 79 20 4a 28 c4 c1 59 f9 e0 c4 c1 51 f9 e9 c4 42 79 20 42 30 c4 42 79 20 4a 38 c4 c1 49 f9 f0 c4 c1 41 f9 f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 75 95 c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 c5 fa 7f 60 40 c5 fa 7f 68 50 c5 fa 7f 70 60 c5 fa 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 83 c3 40 48 83 ea 40 e9 a2 fe ff ff c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 48 83 c4 40 48 85 d2 74 64 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 40 75 a1 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70'
        Y.simd_call_x64('satir_i8_avx',satir_i8_avx,e,112);return
      end
      if not arm and instruction=='sse2' then
        local satir_i8_sse2='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c e9 02 00 00 48 83 7c 24 20 00 0f 8c dd 02 00 00 48 83 3c 24 00 0f 8c d2 02 00 00 45 31 db 48 83 fa 40 0f 8c 58 02 00 00 48 83 ec 40 f3 0f 7f 34 24 f3 0f 7f 7c 24 10 f3 44 0f 7f 44 24 20 f3 44 0f 7f 4c 24 30 48 83 fa 40 0f 8c 14 02 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 0f 6f 61 40 f3 0f 6f 69 50 f3 0f 6f 71 60 f3 0f 6f 79 70 4c 8b 44 24 70 4c 8b 4c 24 60 4d 85 c9 0f 84 c3 00 00 00 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd c0 66 41 0f fd c9 f3 45 0f 6f 42 10 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd d0 66 41 0f fd d9 f3 45 0f 6f 42 20 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd e0 66 41 0f fd e9 f3 45 0f 6f 42 30 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd f0 66 41 0f fd f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 0f 85 3d ff ff ff 4c 8b 44 24 50 4c 8b 4c 24 40 4d 85 c9 0f 84 c3 00 00 00 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 c0 66 41 0f f9 c9 f3 45 0f 6f 42 10 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 d0 66 41 0f f9 d9 f3 45 0f 6f 42 20 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 e0 66 41 0f f9 e9 f3 45 0f 6f 42 30 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 f0 66 41 0f f9 f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 0f 85 3d ff ff ff f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 f3 0f 7f 60 40 f3 0f 7f 68 50 f3 0f 7f 70 60 f3 0f 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 83 c3 40 48 83 ea 40 e9 e2 fd ff ff f3 0f 6f 34 24 f3 0f 6f 7c 24 10 f3 44 0f 6f 44 24 20 f3 44 0f 6f 4c 24 30 48 83 c4 40 48 85 d2 74 64 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 40 75 a1 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 70'
        if not windows then satir_i8_sse2='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c ae 02 00 00 48 83 7c 24 20 00 0f 8c a2 02 00 00 48 83 3c 24 00 0f 8c 97 02 00 00 45 31 db 48 83 fa 40 0f 8c 1d 02 00 00 48 83 fa 40 0f 8c 13 02 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 0f 6f 61 40 f3 0f 6f 69 50 f3 0f 6f 71 60 f3 0f 6f 79 70 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 0f 84 c3 00 00 00 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd c0 66 41 0f fd c9 f3 45 0f 6f 42 10 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd d0 66 41 0f fd d9 f3 45 0f 6f 42 20 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd e0 66 41 0f fd e9 f3 45 0f 6f 42 30 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f fd f0 66 41 0f fd f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 0f 85 3d ff ff ff 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 0f 84 c3 00 00 00 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 c0 66 41 0f f9 c9 f3 45 0f 6f 42 10 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 d0 66 41 0f f9 d9 f3 45 0f 6f 42 20 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 e0 66 41 0f f9 e9 f3 45 0f 6f 42 30 66 45 0f 6f c8 66 45 0f 60 c0 66 45 0f 68 c9 66 41 0f 71 e0 08 66 41 0f 71 e1 08 66 41 0f f9 f0 66 41 0f f9 f9 41 0f 18 4a 40 49 83 c0 08 49 ff c9 0f 85 3d ff ff ff f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 f3 0f 7f 60 40 f3 0f 7f 68 50 f3 0f 7f 70 60 f3 0f 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 83 c3 40 48 83 ea 40 e9 e3 fd ff ff 48 85 d2 74 64 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f be 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 ff c3 48 ff 4c 24 40 75 a1 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 70' end
        Y.simd_call_x64('satir_i8_sse2',satir_i8_sse2,e,112);return
      end
      generate({'call','__t_satırlar_i8_i16_düz',e[3],type='i64'});return
    end
    if special=='satır_topla_çıkar_i16' then
      local wide_done
      if not arm and (instruction=='avx512bw' or (instruction=='auto' and Y.avx512_auto)) then
        local satir_i16_avx512bw='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c 2a 07 00 00 48 83 7c 24 20 00 0f 8c 1e 07 00 00 48 83 3c 24 00 0f 8c 13 07 00 00 48 83 7c 24 20 01 0f 85 98 03 00 00 48 83 3c 24 01 0f 84 fa 01 00 00 48 83 3c 24 02 0f 85 82 03 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 5c 24 10 4d 8b 0b 4d 8b 53 08 48 81 ea 80 00 00 00 0f 8c 1f 01 00 00 48 81 fa 00 01 00 00 7c 60 41 0f 18 88 00 02 00 00 41 0f 18 88 40 02 00 00 41 0f 18 88 80 02 00 00 41 0f 18 88 c0 02 00 00 41 0f 18 89 00 02 00 00 41 0f 18 89 40 02 00 00 41 0f 18 89 80 02 00 00 41 0f 18 89 c0 02 00 00 41 0f 18 8a 00 02 00 00 41 0f 18 8a 40 02 00 00 41 0f 18 8a 80 02 00 00 41 0f 18 8a c0 02 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 c1 7d 40 fd 00 62 c1 75 40 fd 48 01 62 c1 6d 40 fd 50 02 62 c1 65 40 fd 58 03 62 c1 7d 40 f9 01 62 c1 75 40 f9 49 01 62 c1 6d 40 f9 51 02 62 c1 65 40 f9 59 03 62 c1 7d 40 f9 02 62 c1 75 40 f9 4a 01 62 c1 6d 40 f9 52 02 62 c1 65 40 f9 5a 03 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c0 00 01 00 00 49 81 c1 00 01 00 00 49 81 c2 00 01 00 00 48 81 ea 80 00 00 00 0f 8d e1 fe ff ff 48 81 c2 80 00 00 00 48 83 fa 40 7c 67 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 c1 7d 40 fd 00 62 c1 75 40 fd 48 01 62 c1 7d 40 f9 01 62 c1 75 40 f9 49 01 62 c1 7d 40 f9 02 62 c1 75 40 f9 4a 01 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c0 80 00 00 00 49 81 c1 80 00 00 00 49 81 c2 80 00 00 00 48 83 ea 40 48 85 d2 0f 84 30 05 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 45 2b 1a 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 49 83 c2 02 48 ff ca 75 d3 e9 fe 04 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 4c 24 10 4d 8b 09 48 81 ea 80 00 00 00 0f 8c dd 00 00 00 48 81 fa 00 01 00 00 7c 40 41 0f 18 88 00 02 00 00 41 0f 18 88 40 02 00 00 41 0f 18 88 80 02 00 00 41 0f 18 88 c0 02 00 00 41 0f 18 89 00 02 00 00 41 0f 18 89 40 02 00 00 41 0f 18 89 80 02 00 00 41 0f 18 89 c0 02 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 c1 7d 40 fd 00 62 c1 75 40 fd 48 01 62 c1 6d 40 fd 50 02 62 c1 65 40 fd 58 03 62 c1 7d 40 f9 01 62 c1 75 40 f9 49 01 62 c1 6d 40 f9 51 02 62 c1 65 40 f9 59 03 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c0 00 01 00 00 49 81 c1 00 01 00 00 48 81 ea 80 00 00 00 0f 8d 23 ff ff ff 48 81 c2 80 00 00 00 48 83 fa 40 7c 53 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 c1 7d 40 fd 00 62 c1 75 40 fd 48 01 62 c1 7d 40 f9 01 62 c1 75 40 f9 49 01 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c0 80 00 00 00 49 81 c1 80 00 00 00 48 83 ea 40 48 85 d2 0f 84 9b 03 00 00 44 0f b7 11 45 0f b7 18 45 01 da 45 0f b7 19 45 29 da 66 44 89 10 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 48 ff ca 75 d5 e9 6b 03 00 00 4d 31 db 48 81 fa 00 01 00 00 0f 8c 77 01 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 e1 ff 48 6f 61 04 62 e1 ff 48 6f 69 05 62 e1 ff 48 6f 71 06 62 e1 ff 48 6f 79 07 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 66 4d 8b 10 4d 01 da 41 0f 18 8a 00 02 00 00 41 0f 18 8a 80 02 00 00 41 0f 18 8a 00 03 00 00 41 0f 18 8a 80 03 00 00 62 c1 7d 40 fd 02 62 c1 75 40 fd 4a 01 62 c1 6d 40 fd 52 02 62 c1 65 40 fd 5a 03 62 c1 5d 40 fd 62 04 62 c1 55 40 fd 6a 05 62 c1 4d 40 fd 72 06 62 c1 45 40 fd 7a 07 49 83 c0 08 49 ff c9 75 9a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 66 4d 8b 10 4d 01 da 41 0f 18 8a 00 02 00 00 41 0f 18 8a 80 02 00 00 41 0f 18 8a 00 03 00 00 41 0f 18 8a 80 03 00 00 62 c1 7d 40 f9 02 62 c1 75 40 f9 4a 01 62 c1 6d 40 f9 52 02 62 c1 65 40 f9 5a 03 62 c1 5d 40 f9 62 04 62 c1 55 40 f9 6a 05 62 c1 4d 40 f9 72 06 62 c1 45 40 f9 7a 07 49 83 c0 08 49 ff c9 75 9a 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 62 e1 ff 48 7f 60 04 62 e1 ff 48 7f 68 05 62 e1 ff 48 7f 70 06 62 e1 ff 48 7f 78 07 48 05 00 02 00 00 48 81 c1 00 02 00 00 49 81 c3 00 02 00 00 48 81 ea 00 01 00 00 e9 7c fe ff ff 48 81 fa 80 00 00 00 0f 8c c7 00 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 2a 4d 8b 10 4d 01 da 62 c1 7d 40 fd 02 62 c1 75 40 fd 4a 01 62 c1 6d 40 fd 52 02 62 c1 65 40 fd 5a 03 49 83 c0 08 49 ff c9 75 d6 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 2a 4d 8b 10 4d 01 da 62 c1 7d 40 f9 02 62 c1 75 40 f9 4a 01 62 c1 6d 40 f9 52 02 62 c1 65 40 f9 5a 03 49 83 c0 08 49 ff c9 75 d6 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 62 e1 ff 48 7f 50 02 62 e1 ff 48 7f 58 03 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c3 00 01 00 00 48 81 ea 80 00 00 00 e9 2c ff ff ff 48 83 fa 40 0f 8c 8c 00 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 1c 4d 8b 10 4d 01 da 62 c1 7d 40 fd 02 62 c1 75 40 fd 4a 01 49 83 c0 08 49 ff c9 75 e4 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 1c 4d 8b 10 4d 01 da 62 c1 7d 40 f9 02 62 c1 75 40 f9 4a 01 49 83 c0 08 49 ff c9 75 e4 62 e1 ff 48 7f 00 62 e1 ff 48 7f 48 01 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c3 80 00 00 00 48 83 ea 40 e9 6a ff ff ff 48 85 d2 74 75 48 8b 4c 24 50 46 0f b7 0c 19 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 1d c4 c1 79 6e e9 49 8b 08 46 0f b7 0c 19 c5 f9 7e e9 41 01 c9 49 83 c0 08 49 ff ca 75 e3 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 20 c4 c1 79 6e e9 49 8b 08 46 0f b7 0c 19 c5 f9 7e e9 44 29 c9 41 89 c9 49 83 c0 08 49 ff ca 75 e0 66 44 89 08 48 83 c0 02 49 83 c3 02 48 ff ca eb 86 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70'
        if instruction=='avx512bw' then Y.simd_call_x64('satir_i16_avx512bw',satir_i16_avx512bw,e,112);return end
        local fallback=label();wide_done=label()
        H.x64_cpu_dal(16,fallback)
        Y.simd_call_x64('satir_i16_avx512bw',satir_i16_avx512bw,e,112);jump(wide_done);mark(fallback)
      end
      if not arm and instruction=='auto' then
        local fallback,fallback2,done=label(),label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        H.x64_cpu_dal(2,fallback2)
        instruction='avx';generate(e);instruction='auto';jump(done);mark(fallback2)
        instruction='sse2';generate(e);instruction='auto';mark(done)
        if wide_done then mark(wide_done) end;return
      end
      if not arm and instruction=='avx' then

        local satir_i16_avx='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c 78 03 00 00 48 83 7c 24 20 00 0f 8c 6c 03 00 00 48 83 3c 24 00 0f 8c 61 03 00 00 48 83 7c 24 20 01 0f 85 ad 01 00 00 48 83 3c 24 01 0f 84 ee 00 00 00 48 83 3c 24 02 0f 85 97 01 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 5c 24 10 4d 8b 0b 4d 8b 53 08 48 83 ea 20 0f 8c 89 00 00 00 c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 51 20 c5 fa 6f 59 30 c4 c1 79 fd 00 c4 c1 71 fd 48 10 c4 c1 69 fd 50 20 c4 c1 61 fd 58 30 c4 c1 79 f9 01 c4 c1 71 f9 49 10 c4 c1 69 f9 51 20 c4 c1 61 f9 59 30 c4 c1 79 f9 02 c4 c1 71 f9 4a 10 c4 c1 69 f9 52 20 c4 c1 61 f9 5a 30 c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 48 83 c0 40 48 83 c1 40 49 83 c0 40 49 83 c1 40 49 83 c2 40 48 83 ea 20 0f 8d 77 ff ff ff 48 83 c2 20 0f 84 8a 02 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 45 2b 1a 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 49 83 c2 02 48 ff ca 75 d3 e9 58 02 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 4c 24 10 4d 8b 09 48 83 ea 20 7c 6a c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 51 20 c5 fa 6f 59 30 c4 c1 79 fd 00 c4 c1 71 fd 48 10 c4 c1 69 fd 50 20 c4 c1 61 fd 58 30 c4 c1 79 f9 01 c4 c1 71 f9 49 10 c4 c1 69 f9 51 20 c4 c1 61 f9 59 30 c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 48 83 c0 40 48 83 c1 40 49 83 c0 40 49 83 c1 40 48 83 ea 20 7d 96 48 83 c2 20 0f 84 ce 01 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 48 ff ca 75 db e9 a4 01 00 00 45 31 db 48 83 fa 40 0f 8c 2d 01 00 00 48 83 ec 20 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 48 83 fa 40 0f 8c 05 01 00 00 c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 51 20 c5 fa 6f 59 30 c5 fa 6f 61 40 c5 fa 6f 69 50 c5 fa 6f 71 60 c5 fa 6f 79 70 4c 8b 44 24 50 4c 8b 4c 24 40 4d 85 c9 74 3e 4d 8b 10 4d 01 da c4 c1 79 fd 02 c4 c1 71 fd 4a 10 c4 c1 69 fd 52 20 c4 c1 61 fd 5a 30 c4 c1 59 fd 62 40 c4 c1 51 fd 6a 50 c4 c1 49 fd 72 60 c4 c1 41 fd 7a 70 49 83 c0 08 49 ff c9 75 c2 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 3e 4d 8b 10 4d 01 da c4 c1 79 f9 02 c4 c1 71 f9 4a 10 c4 c1 69 f9 52 20 c4 c1 61 f9 5a 30 c4 c1 59 f9 62 40 c4 c1 51 f9 6a 50 c4 c1 49 f9 72 60 c4 c1 41 f9 7a 70 49 83 c0 08 49 ff c9 75 c2 c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 c5 fa 7f 60 40 c5 fa 7f 68 50 c5 fa 7f 70 60 c5 fa 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c3 80 00 00 00 48 83 ea 40 e9 f1 fe ff ff c5 fa 6f 34 24 c5 fa 6f 7c 24 10 48 83 c4 20 48 85 d2 74 65 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f b7 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 83 c3 02 48 ff 4c 24 40 75 a0 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70'
        if not windows then satir_i16_avx='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c 59 03 00 00 48 83 7c 24 20 00 0f 8c 4d 03 00 00 48 83 3c 24 00 0f 8c 42 03 00 00 48 83 7c 24 20 01 0f 85 ad 01 00 00 48 83 3c 24 01 0f 84 ee 00 00 00 48 83 3c 24 02 0f 85 97 01 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 5c 24 10 4d 8b 0b 4d 8b 53 08 48 83 ea 20 0f 8c 89 00 00 00 c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 51 20 c5 fa 6f 59 30 c4 c1 79 fd 00 c4 c1 71 fd 48 10 c4 c1 69 fd 50 20 c4 c1 61 fd 58 30 c4 c1 79 f9 01 c4 c1 71 f9 49 10 c4 c1 69 f9 51 20 c4 c1 61 f9 59 30 c4 c1 79 f9 02 c4 c1 71 f9 4a 10 c4 c1 69 f9 52 20 c4 c1 61 f9 5a 30 c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 48 83 c0 40 48 83 c1 40 49 83 c0 40 49 83 c1 40 49 83 c2 40 48 83 ea 20 0f 8d 77 ff ff ff 48 83 c2 20 0f 84 6b 02 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 45 2b 1a 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 49 83 c2 02 48 ff ca 75 d3 e9 39 02 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 4c 24 10 4d 8b 09 48 83 ea 20 7c 6a c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 51 20 c5 fa 6f 59 30 c4 c1 79 fd 00 c4 c1 71 fd 48 10 c4 c1 69 fd 50 20 c4 c1 61 fd 58 30 c4 c1 79 f9 01 c4 c1 71 f9 49 10 c4 c1 69 f9 51 20 c4 c1 61 f9 59 30 c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 48 83 c0 40 48 83 c1 40 49 83 c0 40 49 83 c1 40 48 83 ea 20 7d 96 48 83 c2 20 0f 84 af 01 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 48 ff ca 75 db e9 85 01 00 00 45 31 db 48 83 fa 40 0f 8c 0e 01 00 00 48 83 fa 40 0f 8c 04 01 00 00 c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 51 20 c5 fa 6f 59 30 c5 fa 6f 61 40 c5 fa 6f 69 50 c5 fa 6f 71 60 c5 fa 6f 79 70 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 3e 4d 8b 10 4d 01 da c4 c1 79 fd 02 c4 c1 71 fd 4a 10 c4 c1 69 fd 52 20 c4 c1 61 fd 5a 30 c4 c1 59 fd 62 40 c4 c1 51 fd 6a 50 c4 c1 49 fd 72 60 c4 c1 41 fd 7a 70 49 83 c0 08 49 ff c9 75 c2 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3e 4d 8b 10 4d 01 da c4 c1 79 f9 02 c4 c1 71 f9 4a 10 c4 c1 69 f9 52 20 c4 c1 61 f9 5a 30 c4 c1 59 f9 62 40 c4 c1 51 f9 6a 50 c4 c1 49 f9 72 60 c4 c1 41 f9 7a 70 49 83 c0 08 49 ff c9 75 c2 c5 fa 7f 00 c5 fa 7f 48 10 c5 fa 7f 50 20 c5 fa 7f 58 30 c5 fa 7f 60 40 c5 fa 7f 68 50 c5 fa 7f 70 60 c5 fa 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c3 80 00 00 00 48 83 ea 40 e9 f2 fe ff ff 48 85 d2 74 65 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f b7 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 83 c3 02 48 ff 4c 24 40 75 a0 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70' end
        Y.simd_call_x64('satir_i16_avx',satir_i16_avx,e,112);return
      end
      if not arm and instruction=='sse2' then
        local satir_i16_sse2='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c 2e 04 00 00 48 83 7c 24 20 00 0f 8c 22 04 00 00 48 83 3c 24 00 0f 8c 17 04 00 00 48 83 7c 24 20 01 0f 85 05 02 00 00 48 83 3c 24 01 0f 84 1e 01 00 00 48 83 3c 24 02 0f 85 ef 01 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 5c 24 10 4d 8b 0b 4d 8b 53 08 48 83 ea 20 0f 8c b9 00 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 41 0f 6f 20 66 0f fd c4 f3 41 0f 6f 60 10 66 0f fd cc f3 41 0f 6f 60 20 66 0f fd d4 f3 41 0f 6f 60 30 66 0f fd dc f3 41 0f 6f 21 66 0f f9 c4 f3 41 0f 6f 61 10 66 0f f9 cc f3 41 0f 6f 61 20 66 0f f9 d4 f3 41 0f 6f 61 30 66 0f f9 dc f3 41 0f 6f 22 66 0f f9 c4 f3 41 0f 6f 62 10 66 0f f9 cc f3 41 0f 6f 62 20 66 0f f9 d4 f3 41 0f 6f 62 30 66 0f f9 dc f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 48 83 c0 40 48 83 c1 40 49 83 c0 40 49 83 c1 40 49 83 c2 40 48 83 ea 20 0f 8d 47 ff ff ff 48 83 c2 20 0f 84 10 03 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 45 2b 1a 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 49 83 c2 02 48 ff ca 75 d3 e9 de 02 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 4c 24 10 4d 8b 09 48 83 ea 20 0f 8c 8e 00 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 41 0f 6f 20 66 0f fd c4 f3 41 0f 6f 60 10 66 0f fd cc f3 41 0f 6f 60 20 66 0f fd d4 f3 41 0f 6f 60 30 66 0f fd dc f3 41 0f 6f 21 66 0f f9 c4 f3 41 0f 6f 61 10 66 0f f9 cc f3 41 0f 6f 61 20 66 0f f9 d4 f3 41 0f 6f 61 30 66 0f f9 dc f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 48 83 c0 40 48 83 c1 40 49 83 c0 40 49 83 c1 40 48 83 ea 20 0f 8d 72 ff ff ff 48 83 c2 20 0f 84 2c 02 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 48 ff ca 75 db e9 02 02 00 00 45 31 db 48 83 fa 40 0f 8c 8b 01 00 00 48 83 ec 30 f3 0f 7f 34 24 f3 0f 7f 7c 24 10 f3 44 0f 7f 44 24 20 48 83 fa 40 0f 8c 55 01 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 0f 6f 61 40 f3 0f 6f 69 50 f3 0f 6f 71 60 f3 0f 6f 79 70 4c 8b 44 24 60 4c 8b 4c 24 50 4d 85 c9 74 66 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 41 0f fd c0 f3 45 0f 6f 42 10 66 41 0f fd c8 f3 45 0f 6f 42 20 66 41 0f fd d0 f3 45 0f 6f 42 30 66 41 0f fd d8 f3 45 0f 6f 42 40 66 41 0f fd e0 f3 45 0f 6f 42 50 66 41 0f fd e8 f3 45 0f 6f 42 60 66 41 0f fd f0 f3 45 0f 6f 42 70 66 41 0f fd f8 49 83 c0 08 49 ff c9 75 9a 4c 8b 44 24 40 4c 8b 4c 24 30 4d 85 c9 74 66 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 41 0f f9 c0 f3 45 0f 6f 42 10 66 41 0f f9 c8 f3 45 0f 6f 42 20 66 41 0f f9 d0 f3 45 0f 6f 42 30 66 41 0f f9 d8 f3 45 0f 6f 42 40 66 41 0f f9 e0 f3 45 0f 6f 42 50 66 41 0f f9 e8 f3 45 0f 6f 42 60 66 41 0f f9 f0 f3 45 0f 6f 42 70 66 41 0f f9 f8 49 83 c0 08 49 ff c9 75 9a f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 f3 0f 7f 60 40 f3 0f 7f 68 50 f3 0f 7f 70 60 f3 0f 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c3 80 00 00 00 48 83 ea 40 e9 a1 fe ff ff f3 0f 6f 34 24 f3 0f 6f 7c 24 10 f3 44 0f 6f 44 24 20 48 83 c4 30 48 85 d2 74 65 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f b7 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 83 c3 02 48 ff 4c 24 40 75 a0 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 70'
        if not windows then satir_i16_sse2='48 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 48 85 d2 0f 8c 01 04 00 00 48 83 7c 24 20 00 0f 8c f5 03 00 00 48 83 3c 24 00 0f 8c ea 03 00 00 48 83 7c 24 20 01 0f 85 05 02 00 00 48 83 3c 24 01 0f 84 1e 01 00 00 48 83 3c 24 02 0f 85 ef 01 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 5c 24 10 4d 8b 0b 4d 8b 53 08 48 83 ea 20 0f 8c b9 00 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 41 0f 6f 20 66 0f fd c4 f3 41 0f 6f 60 10 66 0f fd cc f3 41 0f 6f 60 20 66 0f fd d4 f3 41 0f 6f 60 30 66 0f fd dc f3 41 0f 6f 21 66 0f f9 c4 f3 41 0f 6f 61 10 66 0f f9 cc f3 41 0f 6f 61 20 66 0f f9 d4 f3 41 0f 6f 61 30 66 0f f9 dc f3 41 0f 6f 22 66 0f f9 c4 f3 41 0f 6f 62 10 66 0f f9 cc f3 41 0f 6f 62 20 66 0f f9 d4 f3 41 0f 6f 62 30 66 0f f9 dc f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 48 83 c0 40 48 83 c1 40 49 83 c0 40 49 83 c1 40 49 83 c2 40 48 83 ea 20 0f 8d 47 ff ff ff 48 83 c2 20 0f 84 e3 02 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 45 2b 1a 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 49 83 c2 02 48 ff ca 75 d3 e9 b1 02 00 00 4c 8b 44 24 30 4d 8b 00 4c 8b 4c 24 10 4d 8b 09 48 83 ea 20 0f 8c 8e 00 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 41 0f 6f 20 66 0f fd c4 f3 41 0f 6f 60 10 66 0f fd cc f3 41 0f 6f 60 20 66 0f fd d4 f3 41 0f 6f 60 30 66 0f fd dc f3 41 0f 6f 21 66 0f f9 c4 f3 41 0f 6f 61 10 66 0f f9 cc f3 41 0f 6f 61 20 66 0f f9 d4 f3 41 0f 6f 61 30 66 0f f9 dc f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 48 83 c0 40 48 83 c1 40 49 83 c0 40 49 83 c1 40 48 83 ea 20 0f 8d 72 ff ff ff 48 83 c2 20 0f 84 ff 01 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 48 ff ca 75 db e9 d5 01 00 00 45 31 db 48 83 fa 40 0f 8c 5e 01 00 00 48 83 fa 40 0f 8c 54 01 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 51 20 f3 0f 6f 59 30 f3 0f 6f 61 40 f3 0f 6f 69 50 f3 0f 6f 71 60 f3 0f 6f 79 70 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 66 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 41 0f fd c0 f3 45 0f 6f 42 10 66 41 0f fd c8 f3 45 0f 6f 42 20 66 41 0f fd d0 f3 45 0f 6f 42 30 66 41 0f fd d8 f3 45 0f 6f 42 40 66 41 0f fd e0 f3 45 0f 6f 42 50 66 41 0f fd e8 f3 45 0f 6f 42 60 66 41 0f fd f0 f3 45 0f 6f 42 70 66 41 0f fd f8 49 83 c0 08 49 ff c9 75 9a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 66 4d 8b 10 4d 01 da f3 45 0f 6f 02 66 41 0f f9 c0 f3 45 0f 6f 42 10 66 41 0f f9 c8 f3 45 0f 6f 42 20 66 41 0f f9 d0 f3 45 0f 6f 42 30 66 41 0f f9 d8 f3 45 0f 6f 42 40 66 41 0f f9 e0 f3 45 0f 6f 42 50 66 41 0f f9 e8 f3 45 0f 6f 42 60 66 41 0f f9 f0 f3 45 0f 6f 42 70 66 41 0f f9 f8 49 83 c0 08 49 ff c9 75 9a f3 0f 7f 00 f3 0f 7f 48 10 f3 0f 7f 50 20 f3 0f 7f 58 30 f3 0f 7f 60 40 f3 0f 7f 68 50 f3 0f 7f 70 60 f3 0f 7f 78 70 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c3 80 00 00 00 48 83 ea 40 e9 a2 fe ff ff 48 85 d2 74 65 48 89 54 24 40 44 0f b7 09 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 14 49 8b 10 42 0f b7 14 1a 41 01 d1 49 83 c0 08 49 ff ca 75 ec 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 14 49 8b 10 42 0f b7 14 1a 41 29 d1 49 83 c0 08 49 ff ca 75 ec 66 44 89 08 48 83 c0 02 48 83 c1 02 49 83 c3 02 48 ff 4c 24 40 75 a0 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 70' end
        Y.simd_call_x64('satir_i16_sse2',satir_i16_sse2,e,112);return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512') then

        local satir_i16_avx2='48 8b 54 24 40 48 85 d2 0f 8c 6b 05 00 00 48 83 7c 24 20 00 0f 8c 5f 05 00 00 48 83 3c 24 00 0f 8c 54 05 00 00 48 83 7c 24 20 01 0f 85 4a 02 00 00 48 83 3c 24 01 0f 84 3f 01 00 00 48 83 3c 24 02 0f 85 34 02 00 00 48 8b 44 24 60 48 8b 4c 24 50 4c 8b 44 24 30 4d 8b 00 4c 8b 5c 24 10 4d 8b 0b 4d 8b 53 08 48 83 ea 40 0f 8c d0 00 00 00 48 81 fa 00 01 00 00 7c 30 41 0f 18 88 00 02 00 00 41 0f 18 88 40 02 00 00 41 0f 18 89 00 02 00 00 41 0f 18 89 40 02 00 00 41 0f 18 8a 00 02 00 00 41 0f 18 8a 40 02 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c4 c1 7d fd 00 c4 c1 75 fd 48 20 c4 c1 6d fd 50 40 c4 c1 65 fd 58 60 c4 c1 7d f9 01 c4 c1 75 f9 49 20 c4 c1 6d f9 51 40 c4 c1 65 f9 59 60 c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c0 80 00 00 00 49 81 c1 80 00 00 00 49 81 c2 80 00 00 00 48 83 ea 40 0f 8d 30 ff ff ff 48 83 c2 40 0f 84 2c 04 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 45 2b 1a 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 49 83 c2 02 48 ff ca 75 d3 e9 fa 03 00 00 48 8b 44 24 60 48 8b 4c 24 50 4c 8b 44 24 30 4d 8b 00 4c 8b 4c 24 10 4d 8b 09 48 83 ea 40 0f 8c a2 00 00 00 48 81 fa 00 01 00 00 7c 20 41 0f 18 88 00 02 00 00 41 0f 18 88 40 02 00 00 41 0f 18 89 00 02 00 00 41 0f 18 89 40 02 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c4 c1 7d fd 00 c4 c1 75 fd 48 20 c4 c1 6d fd 50 40 c4 c1 65 fd 58 60 c4 c1 7d f9 01 c4 c1 75 f9 49 20 c4 c1 6d f9 51 40 c4 c1 65 f9 59 60 c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c0 80 00 00 00 49 81 c1 80 00 00 00 48 83 ea 40 0f 8d 5e ff ff ff 48 83 c2 40 0f 84 2a 03 00 00 44 0f b7 11 45 0f b7 18 45 01 da 45 0f b7 19 45 29 da 66 44 89 10 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 48 ff ca 75 d5 e9 fa 02 00 00 48 81 fa 80 00 00 00 0f 8c b0 01 00 00 48 83 ec 20 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 48 8b 84 24 80 00 00 00 48 8b 4c 24 70 45 31 db c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 50 4c 8b 4c 24 40 4d 85 c9 74 6a 4d 8b 10 4d 01 da 41 0f 18 8a 00 01 00 00 41 0f 18 8a 40 01 00 00 41 0f 18 8a 80 01 00 00 41 0f 18 8a c0 01 00 00 c4 c1 7d fd 02 c4 c1 75 fd 4a 20 c4 c1 6d fd 52 40 c4 c1 65 fd 5a 60 c4 c1 5d fd a2 80 00 00 00 c4 c1 55 fd aa a0 00 00 00 c4 c1 4d fd b2 c0 00 00 00 c4 c1 45 fd ba e0 00 00 00 49 83 c0 08 49 ff c9 75 96 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 6a 4d 8b 10 4d 01 da 41 0f 18 8a 00 01 00 00 41 0f 18 8a 40 01 00 00 41 0f 18 8a 80 01 00 00 41 0f 18 8a c0 01 00 00 c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 c4 c1 5d f9 a2 80 00 00 00 c4 c1 55 f9 aa a0 00 00 00 c4 c1 4d f9 b2 c0 00 00 00 c4 c1 45 f9 ba e0 00 00 00 49 83 c0 08 49 ff c9 75 96 c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c3 00 01 00 00 48 81 ea 80 00 00 00 48 81 fa 80 00 00 00 0f 8d 80 fe ff ff c5 fa 6f 34 24 c5 fa 6f 7c 24 10 48 83 c4 20 eb 0d 48 8b 44 24 60 48 8b 4c 24 50 45 31 db 48 83 fa 40 0f 8c ac 00 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 26 4d 8b 10 4d 01 da c4 c1 7d fd 02 c4 c1 75 fd 4a 20 c4 c1 6d fd 52 40 c4 c1 65 fd 5a 60 49 83 c0 08 49 ff c9 75 da 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 26 4d 8b 10 4d 01 da c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 49 83 c0 08 49 ff c9 75 da c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c3 80 00 00 00 48 83 ea 40 e9 4a ff ff ff 48 85 d2 74 75 48 8b 4c 24 50 46 0f b7 0c 19 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 1d c4 c1 79 6e e9 49 8b 08 46 0f b7 0c 19 c5 f9 7e e9 41 01 c9 49 83 c0 08 49 ff ca 75 e3 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 20 c4 c1 79 6e e9 49 8b 08 46 0f b7 0c 19 c5 f9 7e e9 44 29 c9 41 89 c9 49 83 c0 08 49 ff ca 75 e0 66 44 89 08 48 83 c0 02 49 83 c3 02 48 ff ca eb 86 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70'
        if not windows then satir_i16_avx2='48 8b 54 24 40 48 85 d2 0f 8c 49 05 00 00 48 83 7c 24 20 00 0f 8c 3d 05 00 00 48 83 3c 24 00 0f 8c 32 05 00 00 48 83 7c 24 20 01 0f 85 4a 02 00 00 48 83 3c 24 01 0f 84 3f 01 00 00 48 83 3c 24 02 0f 85 34 02 00 00 48 8b 44 24 60 48 8b 4c 24 50 4c 8b 44 24 30 4d 8b 00 4c 8b 5c 24 10 4d 8b 0b 4d 8b 53 08 48 83 ea 40 0f 8c d0 00 00 00 48 81 fa 00 01 00 00 7c 30 41 0f 18 88 00 02 00 00 41 0f 18 88 40 02 00 00 41 0f 18 89 00 02 00 00 41 0f 18 89 40 02 00 00 41 0f 18 8a 00 02 00 00 41 0f 18 8a 40 02 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c4 c1 7d fd 00 c4 c1 75 fd 48 20 c4 c1 6d fd 50 40 c4 c1 65 fd 58 60 c4 c1 7d f9 01 c4 c1 75 f9 49 20 c4 c1 6d f9 51 40 c4 c1 65 f9 59 60 c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c0 80 00 00 00 49 81 c1 80 00 00 00 49 81 c2 80 00 00 00 48 83 ea 40 0f 8d 30 ff ff ff 48 83 c2 40 0f 84 0a 04 00 00 44 0f b7 19 66 45 03 18 66 45 2b 19 66 45 2b 1a 66 44 89 18 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 49 83 c2 02 48 ff ca 75 d3 e9 d8 03 00 00 48 8b 44 24 60 48 8b 4c 24 50 4c 8b 44 24 30 4d 8b 00 4c 8b 4c 24 10 4d 8b 09 48 83 ea 40 0f 8c a2 00 00 00 48 81 fa 00 01 00 00 7c 20 41 0f 18 88 00 02 00 00 41 0f 18 88 40 02 00 00 41 0f 18 89 00 02 00 00 41 0f 18 89 40 02 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c4 c1 7d fd 00 c4 c1 75 fd 48 20 c4 c1 6d fd 50 40 c4 c1 65 fd 58 60 c4 c1 7d f9 01 c4 c1 75 f9 49 20 c4 c1 6d f9 51 40 c4 c1 65 f9 59 60 c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c0 80 00 00 00 49 81 c1 80 00 00 00 48 83 ea 40 0f 8d 5e ff ff ff 48 83 c2 40 0f 84 08 03 00 00 44 0f b7 11 45 0f b7 18 45 01 da 45 0f b7 19 45 29 da 66 44 89 10 48 83 c0 02 48 83 c1 02 49 83 c0 02 49 83 c1 02 48 ff ca 75 d5 e9 d8 02 00 00 48 81 fa 80 00 00 00 0f 8c 8e 01 00 00 48 8b 44 24 60 48 8b 4c 24 50 45 31 db c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 fe 6f a1 80 00 00 00 c5 fe 6f a9 a0 00 00 00 c5 fe 6f b1 c0 00 00 00 c5 fe 6f b9 e0 00 00 00 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 6a 4d 8b 10 4d 01 da 41 0f 18 8a 00 01 00 00 41 0f 18 8a 40 01 00 00 41 0f 18 8a 80 01 00 00 41 0f 18 8a c0 01 00 00 c4 c1 7d fd 02 c4 c1 75 fd 4a 20 c4 c1 6d fd 52 40 c4 c1 65 fd 5a 60 c4 c1 5d fd a2 80 00 00 00 c4 c1 55 fd aa a0 00 00 00 c4 c1 4d fd b2 c0 00 00 00 c4 c1 45 fd ba e0 00 00 00 49 83 c0 08 49 ff c9 75 96 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 6a 4d 8b 10 4d 01 da 41 0f 18 8a 00 01 00 00 41 0f 18 8a 40 01 00 00 41 0f 18 8a 80 01 00 00 41 0f 18 8a c0 01 00 00 c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 c4 c1 5d f9 a2 80 00 00 00 c4 c1 55 f9 aa a0 00 00 00 c4 c1 4d f9 b2 c0 00 00 00 c4 c1 45 f9 ba e0 00 00 00 49 83 c0 08 49 ff c9 75 96 c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fe 7f a0 80 00 00 00 c5 fe 7f a8 a0 00 00 00 c5 fe 7f b0 c0 00 00 00 c5 fe 7f b8 e0 00 00 00 48 05 00 01 00 00 48 81 c1 00 01 00 00 49 81 c3 00 01 00 00 48 81 ea 80 00 00 00 48 81 fa 80 00 00 00 0f 8d 81 fe ff ff eb 0d 48 8b 44 24 60 48 8b 4c 24 50 45 31 db 48 83 fa 40 0f 8c ac 00 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 4c 8b 44 24 30 4c 8b 4c 24 20 4d 85 c9 74 26 4d 8b 10 4d 01 da c4 c1 7d fd 02 c4 c1 75 fd 4a 20 c4 c1 6d fd 52 40 c4 c1 65 fd 5a 60 49 83 c0 08 49 ff c9 75 da 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 26 4d 8b 10 4d 01 da c4 c1 7d f9 02 c4 c1 75 f9 4a 20 c4 c1 6d f9 52 40 c4 c1 65 f9 5a 60 49 83 c0 08 49 ff c9 75 da c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 48 05 80 00 00 00 48 81 c1 80 00 00 00 49 81 c3 80 00 00 00 48 83 ea 40 e9 4a ff ff ff 48 85 d2 74 75 48 8b 4c 24 50 46 0f b7 0c 19 4c 8b 44 24 30 4c 8b 54 24 20 4d 85 d2 74 1d c4 c1 79 6e e9 49 8b 08 46 0f b7 0c 19 c5 f9 7e e9 41 01 c9 49 83 c0 08 49 ff ca 75 e3 4c 8b 44 24 10 4c 8b 14 24 4d 85 d2 74 20 c4 c1 79 6e e9 49 8b 08 46 0f b7 0c 19 c5 f9 7e e9 44 29 c9 41 89 c9 49 83 c0 08 49 ff ca 75 e0 66 44 89 08 48 83 c0 02 49 83 c3 02 48 ff ca eb 86 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70' end
        Y.simd_call_x64('satir_i16_avx2',satir_i16_avx2,e,112);if wide_done then mark(wide_done) end;return
      end
      if arm and instruction=='neon' then
        if not e.yb_hazir then
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        local rows_neon='5f 00 00 f1 8b 47 00 54 9f 00 00 f1 4b 47 00 54 df 00 00 f1 0b 47 00 54 9f 04 00 f1 e1 24 00 54 df 04 00 f1 00 15 00 54 df 08 00 f1 61 24 00 54 68 00 40 f9 a9 28 40 a9 42 00 02 f1 0b 0c 00 54 30 44 40 ad 00 05 40 ad 22 0d 40 ad 44 15 40 ad 10 86 60 4e 31 86 61 4e 42 84 64 4e 63 84 65 4e 10 86 62 6e 31 86 63 6e 10 44 00 ad 32 4c 41 ad 00 05 41 ad 22 0d 41 ad 44 15 41 ad 52 86 60 4e 73 86 61 4e 42 84 64 4e 63 84 65 4e 52 86 62 6e 73 86 63 6e 12 4c 01 ad 34 54 42 ad 00 05 42 ad 22 0d 42 ad 44 15 42 ad 94 86 60 4e b5 86 61 4e 42 84 64 4e 63 84 65 4e 94 86 62 6e b5 86 63 6e 14 54 02 ad 36 5c 43 ad 00 05 43 ad 22 0d 43 ad 44 15 43 ad d6 86 60 4e f7 86 61 4e 42 84 64 4e 63 84 65 4e d6 86 62 6e f7 86 63 6e 16 5c 03 ad 30 44 44 ad 00 05 44 ad 22 0d 44 ad 44 15 44 ad 10 86 60 4e 31 86 61 4e 42 84 64 4e 63 84 65 4e 10 86 62 6e 31 86 63 6e 10 44 04 ad 32 4c 45 ad 00 05 45 ad 22 0d 45 ad 44 15 45 ad 52 86 60 4e 73 86 61 4e 42 84 64 4e 63 84 65 4e 52 86 62 6e 73 86 63 6e 12 4c 05 ad 34 54 46 ad 00 05 46 ad 22 0d 46 ad 44 15 46 ad 94 86 60 4e b5 86 61 4e 42 84 64 4e 63 84 65 4e 94 86 62 6e b5 86 63 6e 14 54 06 ad 36 5c 47 ad 00 05 47 ad 22 0d 47 ad 44 15 47 ad d6 86 60 4e f7 86 61 4e 42 84 64 4e 63 84 65 4e d6 86 62 6e f7 86 63 6e 16 5c 07 ad 00 00 04 91 21 00 04 91 08 01 04 91 29 01 04 91 4a 01 04 91 42 00 02 f1 4a f4 ff 54 42 00 02 b1 60 39 00 54 5f 00 01 f1 8b 06 00 54 30 44 40 ad 00 05 40 ad 22 0d 40 ad 44 15 40 ad 10 86 60 4e 31 86 61 4e 42 84 64 4e 63 84 65 4e 10 86 62 6e 31 86 63 6e 10 44 00 ad 32 4c 41 ad 00 05 41 ad 22 0d 41 ad 44 15 41 ad 52 86 60 4e 73 86 61 4e 42 84 64 4e 63 84 65 4e 52 86 62 6e 73 86 63 6e 12 4c 01 ad 34 54 42 ad 00 05 42 ad 22 0d 42 ad 44 15 42 ad 94 86 60 4e b5 86 61 4e 42 84 64 4e 63 84 65 4e 94 86 62 6e b5 86 63 6e 14 54 02 ad 36 5c 43 ad 00 05 43 ad 22 0d 43 ad 44 15 43 ad d6 86 60 4e f7 86 61 4e 42 84 64 4e 63 84 65 4e d6 86 62 6e f7 86 63 6e 16 5c 03 ad 00 00 02 91 21 00 02 91 08 01 02 91 29 01 02 91 4a 01 02 91 42 00 01 f1 c0 32 00 54 2b 24 40 78 0c 25 40 78 6b 01 0c 0b 2c 25 40 78 6b 01 0c 4b 4c 25 40 78 6b 01 0c 4b 0b 24 00 78 42 04 00 f1 e1 fe ff 54 8b 01 00 14 68 00 40 f9 a9 00 40 f9 42 00 02 f1 eb 08 00 54 30 44 40 ad 00 05 40 ad 22 0d 40 ad 32 4c 41 ad 04 15 41 ad 26 1d 41 ad 10 86 60 4e 31 86 61 4e 52 86 64 4e 73 86 65 4e 10 86 62 6e 31 86 63 6e 52 86 66 6e 73 86 67 6e 10 44 00 ad 12 4c 01 ad 34 54 42 ad 00 05 42 ad 22 0d 42 ad 36 5c 43 ad 04 15 43 ad 26 1d 43 ad 94 86 60 4e b5 86 61 4e d6 86 64 4e f7 86 65 4e 94 86 62 6e b5 86 63 6e d6 86 66 6e f7 86 67 6e 14 54 02 ad 16 5c 03 ad 30 44 44 ad 00 05 44 ad 22 0d 44 ad 32 4c 45 ad 04 15 45 ad 26 1d 45 ad 10 86 60 4e 31 86 61 4e 52 86 64 4e 73 86 65 4e 10 86 62 6e 31 86 63 6e 52 86 66 6e 73 86 67 6e 10 44 04 ad 12 4c 05 ad 34 54 46 ad 00 05 46 ad 22 0d 46 ad 36 5c 47 ad 04 15 47 ad 26 1d 47 ad 94 86 60 4e b5 86 61 4e d6 86 64 4e f7 86 65 4e 94 86 62 6e b5 86 63 6e d6 86 66 6e f7 86 67 6e 14 54 06 ad 16 5c 07 ad 00 00 04 91 21 00 04 91 08 01 04 91 29 01 04 91 42 00 02 f1 6a f7 ff 54 42 00 02 b1 e0 27 00 54 5f 00 01 f1 eb 04 00 54 30 44 40 ad 00 05 40 ad 22 0d 40 ad 32 4c 41 ad 04 15 41 ad 26 1d 41 ad 10 86 60 4e 31 86 61 4e 52 86 64 4e 73 86 65 4e 10 86 62 6e 31 86 63 6e 52 86 66 6e 73 86 67 6e 10 44 00 ad 12 4c 01 ad 34 54 42 ad 00 05 42 ad 22 0d 42 ad 36 5c 43 ad 04 15 43 ad 26 1d 43 ad 94 86 60 4e b5 86 61 4e d6 86 64 4e f7 86 65 4e 94 86 62 6e b5 86 63 6e d6 86 66 6e f7 86 67 6e 14 54 02 ad 16 5c 03 ad 00 00 02 91 21 00 02 91 08 01 02 91 29 01 02 91 42 00 01 f1 e0 22 00 54 2a 24 40 78 0b 25 40 78 2c 25 40 78 4a 01 0b 0b 4a 01 0c 4b 0a 24 00 78 42 04 00 f1 21 ff ff 54 0e 01 00 14 07 00 80 d2 5f 00 02 f1 4b 19 00 54 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad e8 03 03 aa 89 08 00 f1 4b 07 00 54 0a 2d c1 a8 4a 01 07 8b 6b 01 07 8b 40 81 80 f9 40 c1 80 f9 60 81 80 f9 60 c1 80 f9 40 05 40 ad 64 15 40 ad 42 0d 41 ad 66 1d 41 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 10 86 60 4e 31 86 61 4e 52 86 62 4e 73 86 63 4e 40 05 42 ad 64 15 42 ad 42 0d 43 ad 66 1d 43 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 94 86 60 4e b5 86 61 4e d6 86 62 4e f7 86 63 4e 40 05 44 ad 64 15 44 ad 42 0d 45 ad 66 1d 45 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 18 87 60 4e 39 87 61 4e 5a 87 62 4e 7b 87 63 4e 40 05 46 ad 64 15 46 ad 42 0d 47 ad 66 1d 47 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 9c 87 60 4e bd 87 61 4e de 87 62 4e ff 87 63 4e 29 09 00 f1 0a f9 ff 54 3f 05 00 b1 a1 03 00 54 0a 01 40 f9 4a 01 07 8b 40 81 80 f9 40 c1 80 f9 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 86 60 4e 31 86 61 4e 52 86 62 4e 73 86 63 4e 94 86 64 4e b5 86 65 4e d6 86 66 4e f7 86 67 4e 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 18 87 60 4e 39 87 61 4e 5a 87 62 4e 7b 87 63 4e 9c 87 64 4e bd 87 65 4e de 87 66 4e ff 87 67 4e e8 03 05 aa c9 08 00 f1 4b 07 00 54 0a 2d c1 a8 4a 01 07 8b 6b 01 07 8b 40 81 80 f9 40 c1 80 f9 60 81 80 f9 60 c1 80 f9 40 05 40 ad 64 15 40 ad 42 0d 41 ad 66 1d 41 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 10 86 60 6e 31 86 61 6e 52 86 62 6e 73 86 63 6e 40 05 42 ad 64 15 42 ad 42 0d 43 ad 66 1d 43 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 94 86 60 6e b5 86 61 6e d6 86 62 6e f7 86 63 6e 40 05 44 ad 64 15 44 ad 42 0d 45 ad 66 1d 45 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 18 87 60 6e 39 87 61 6e 5a 87 62 6e 7b 87 63 6e 40 05 46 ad 64 15 46 ad 42 0d 47 ad 66 1d 47 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 9c 87 60 6e bd 87 61 6e de 87 62 6e ff 87 63 6e 29 09 00 f1 0a f9 ff 54 3f 05 00 b1 a1 03 00 54 0a 01 40 f9 4a 01 07 8b 40 81 80 f9 40 c1 80 f9 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 86 60 6e 31 86 61 6e 52 86 62 6e 73 86 63 6e 94 86 64 6e b5 86 65 6e d6 86 66 6e f7 86 67 6e 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 18 87 60 6e 39 87 61 6e 5a 87 62 6e 7b 87 63 6e 9c 87 64 6e bd 87 65 6e de 87 66 6e ff 87 67 6e 10 44 00 ad 12 4c 01 ad 14 54 02 ad 16 5c 03 ad 18 64 04 ad 1a 6c 05 ad 1c 74 06 ad 1e 7c 07 ad 00 00 04 91 21 00 04 91 e7 00 04 91 42 00 02 d1 36 ff ff 17 5f 00 01 f1 4b 05 00 54 30 24 df 4c 34 24 df 4c e8 03 03 aa e9 03 04 aa e9 01 00 b4 0a 85 40 f8 4a 01 07 8b 40 25 df 4c 44 25 40 4c 10 86 60 4e 31 86 61 4e 52 86 62 4e 73 86 63 4e 94 86 64 4e b5 86 65 4e d6 86 66 4e f7 86 67 4e 29 05 00 f1 61 fe ff 54 e8 03 05 aa e9 03 06 aa e9 01 00 b4 0a 85 40 f8 4a 01 07 8b 40 25 df 4c 44 25 40 4c 10 86 60 6e 31 86 61 6e 52 86 62 6e 73 86 63 6e 94 86 64 6e b5 86 65 6e d6 86 66 6e f7 86 67 6e 29 05 00 f1 61 fe ff 54 10 24 9f 4c 14 24 9f 4c e7 00 02 91 42 00 01 d1 d6 ff ff 17 c2 02 00 b4 2b 24 40 78 e8 03 03 aa e9 03 04 aa c9 00 00 b4 0a 85 40 f8 4c 69 67 78 6b 01 0c 0b 29 05 00 f1 81 ff ff 54 e8 03 05 aa e9 03 06 aa c9 00 00 b4 0a 85 40 f8 4c 69 67 78 6b 01 0c 4b 29 05 00 f1 81 ff ff 54 0b 24 00 78 e7 08 00 91 42 04 00 d1 eb ff ff 17 00 00 80 d2 02 00 00 14 00 00 80 92'
        if linux then rows_neon='5f 00 00 f1 8b 4a 00 54 9f 00 00 f1 4b 4a 00 54 df 00 00 f1 0b 4a 00 54 9f 04 00 f1 e1 27 00 54 df 04 00 f1 c0 16 00 54 df 08 00 f1 61 27 00 54 68 00 40 f9 a9 28 40 a9 42 00 02 f1 cb 0d 00 54 5f 00 04 f1 ab 01 00 54 00 01 81 f9 00 21 81 f9 00 41 81 f9 00 61 81 f9 20 01 81 f9 20 21 81 f9 20 41 81 f9 20 61 81 f9 40 01 81 f9 40 21 81 f9 40 41 81 f9 40 61 81 f9 30 44 40 ad 00 05 40 ad 22 0d 40 ad 44 15 40 ad 10 86 60 4e 31 86 61 4e 42 84 64 4e 63 84 65 4e 10 86 62 6e 31 86 63 6e 10 44 00 ad 32 4c 41 ad 00 05 41 ad 22 0d 41 ad 44 15 41 ad 52 86 60 4e 73 86 61 4e 42 84 64 4e 63 84 65 4e 52 86 62 6e 73 86 63 6e 12 4c 01 ad 34 54 42 ad 00 05 42 ad 22 0d 42 ad 44 15 42 ad 94 86 60 4e b5 86 61 4e 42 84 64 4e 63 84 65 4e 94 86 62 6e b5 86 63 6e 14 54 02 ad 36 5c 43 ad 00 05 43 ad 22 0d 43 ad 44 15 43 ad d6 86 60 4e f7 86 61 4e 42 84 64 4e 63 84 65 4e d6 86 62 6e f7 86 63 6e 16 5c 03 ad 30 44 44 ad 00 05 44 ad 22 0d 44 ad 44 15 44 ad 10 86 60 4e 31 86 61 4e 42 84 64 4e 63 84 65 4e 10 86 62 6e 31 86 63 6e 10 44 04 ad 32 4c 45 ad 00 05 45 ad 22 0d 45 ad 44 15 45 ad 52 86 60 4e 73 86 61 4e 42 84 64 4e 63 84 65 4e 52 86 62 6e 73 86 63 6e 12 4c 05 ad 34 54 46 ad 00 05 46 ad 22 0d 46 ad 44 15 46 ad 94 86 60 4e b5 86 61 4e 42 84 64 4e 63 84 65 4e 94 86 62 6e b5 86 63 6e 14 54 06 ad 36 5c 47 ad 00 05 47 ad 22 0d 47 ad 44 15 47 ad d6 86 60 4e f7 86 61 4e 42 84 64 4e 63 84 65 4e d6 86 62 6e f7 86 63 6e 16 5c 07 ad 00 00 04 91 21 00 04 91 08 01 04 91 29 01 04 91 4a 01 04 91 42 00 02 f1 8a f2 ff 54 42 00 02 b1 a0 3a 00 54 5f 00 01 f1 8b 06 00 54 30 44 40 ad 00 05 40 ad 22 0d 40 ad 44 15 40 ad 10 86 60 4e 31 86 61 4e 42 84 64 4e 63 84 65 4e 10 86 62 6e 31 86 63 6e 10 44 00 ad 32 4c 41 ad 00 05 41 ad 22 0d 41 ad 44 15 41 ad 52 86 60 4e 73 86 61 4e 42 84 64 4e 63 84 65 4e 52 86 62 6e 73 86 63 6e 12 4c 01 ad 34 54 42 ad 00 05 42 ad 22 0d 42 ad 44 15 42 ad 94 86 60 4e b5 86 61 4e 42 84 64 4e 63 84 65 4e 94 86 62 6e b5 86 63 6e 14 54 02 ad 36 5c 43 ad 00 05 43 ad 22 0d 43 ad 44 15 43 ad d6 86 60 4e f7 86 61 4e 42 84 64 4e 63 84 65 4e d6 86 62 6e f7 86 63 6e 16 5c 03 ad 00 00 02 91 21 00 02 91 08 01 02 91 29 01 02 91 4a 01 02 91 42 00 01 f1 00 34 00 54 2b 24 40 78 0c 25 40 78 6b 01 0c 0b 2c 25 40 78 6b 01 0c 4b 4c 25 40 78 6b 01 0c 4b 0b 24 00 78 42 04 00 f1 e1 fe ff 54 95 01 00 14 68 00 40 f9 a9 00 40 f9 42 00 02 f1 2b 0a 00 54 5f 00 04 f1 2b 01 00 54 00 01 81 f9 00 21 81 f9 00 41 81 f9 00 61 81 f9 20 01 81 f9 20 21 81 f9 20 41 81 f9 20 61 81 f9 30 44 40 ad 00 05 40 ad 22 0d 40 ad 32 4c 41 ad 04 15 41 ad 26 1d 41 ad 10 86 60 4e 31 86 61 4e 52 86 64 4e 73 86 65 4e 10 86 62 6e 31 86 63 6e 52 86 66 6e 73 86 67 6e 10 44 00 ad 12 4c 01 ad 34 54 42 ad 00 05 42 ad 22 0d 42 ad 36 5c 43 ad 04 15 43 ad 26 1d 43 ad 94 86 60 4e b5 86 61 4e d6 86 64 4e f7 86 65 4e 94 86 62 6e b5 86 63 6e d6 86 66 6e f7 86 67 6e 14 54 02 ad 16 5c 03 ad 30 44 44 ad 00 05 44 ad 22 0d 44 ad 32 4c 45 ad 04 15 45 ad 26 1d 45 ad 10 86 60 4e 31 86 61 4e 52 86 64 4e 73 86 65 4e 10 86 62 6e 31 86 63 6e 52 86 66 6e 73 86 67 6e 10 44 04 ad 12 4c 05 ad 34 54 46 ad 00 05 46 ad 22 0d 46 ad 36 5c 47 ad 04 15 47 ad 26 1d 47 ad 94 86 60 4e b5 86 61 4e d6 86 64 4e f7 86 65 4e 94 86 62 6e b5 86 63 6e d6 86 66 6e f7 86 67 6e 14 54 06 ad 16 5c 07 ad 00 00 04 91 21 00 04 91 08 01 04 91 29 01 04 91 42 00 02 f1 2a f6 ff 54 42 00 02 b1 e0 27 00 54 5f 00 01 f1 eb 04 00 54 30 44 40 ad 00 05 40 ad 22 0d 40 ad 32 4c 41 ad 04 15 41 ad 26 1d 41 ad 10 86 60 4e 31 86 61 4e 52 86 64 4e 73 86 65 4e 10 86 62 6e 31 86 63 6e 52 86 66 6e 73 86 67 6e 10 44 00 ad 12 4c 01 ad 34 54 42 ad 00 05 42 ad 22 0d 42 ad 36 5c 43 ad 04 15 43 ad 26 1d 43 ad 94 86 60 4e b5 86 61 4e d6 86 64 4e f7 86 65 4e 94 86 62 6e b5 86 63 6e d6 86 66 6e f7 86 67 6e 14 54 02 ad 16 5c 03 ad 00 00 02 91 21 00 02 91 08 01 02 91 29 01 02 91 42 00 01 f1 e0 22 00 54 2a 24 40 78 0b 25 40 78 2c 25 40 78 4a 01 0b 0b 4a 01 0c 4b 0a 24 00 78 42 04 00 f1 21 ff ff 54 0e 01 00 14 07 00 80 d2 5f 00 02 f1 4b 19 00 54 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad e8 03 03 aa 89 08 00 f1 4b 07 00 54 0a 2d c1 a8 4a 01 07 8b 6b 01 07 8b 40 81 80 f9 40 c1 80 f9 60 81 80 f9 60 c1 80 f9 40 05 40 ad 64 15 40 ad 42 0d 41 ad 66 1d 41 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 10 86 60 4e 31 86 61 4e 52 86 62 4e 73 86 63 4e 40 05 42 ad 64 15 42 ad 42 0d 43 ad 66 1d 43 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 94 86 60 4e b5 86 61 4e d6 86 62 4e f7 86 63 4e 40 05 44 ad 64 15 44 ad 42 0d 45 ad 66 1d 45 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 18 87 60 4e 39 87 61 4e 5a 87 62 4e 7b 87 63 4e 40 05 46 ad 64 15 46 ad 42 0d 47 ad 66 1d 47 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 9c 87 60 4e bd 87 61 4e de 87 62 4e ff 87 63 4e 29 09 00 f1 0a f9 ff 54 3f 05 00 b1 a1 03 00 54 0a 01 40 f9 4a 01 07 8b 40 81 80 f9 40 c1 80 f9 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 86 60 4e 31 86 61 4e 52 86 62 4e 73 86 63 4e 94 86 64 4e b5 86 65 4e d6 86 66 4e f7 86 67 4e 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 18 87 60 4e 39 87 61 4e 5a 87 62 4e 7b 87 63 4e 9c 87 64 4e bd 87 65 4e de 87 66 4e ff 87 67 4e e8 03 05 aa c9 08 00 f1 4b 07 00 54 0a 2d c1 a8 4a 01 07 8b 6b 01 07 8b 40 81 80 f9 40 c1 80 f9 60 81 80 f9 60 c1 80 f9 40 05 40 ad 64 15 40 ad 42 0d 41 ad 66 1d 41 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 10 86 60 6e 31 86 61 6e 52 86 62 6e 73 86 63 6e 40 05 42 ad 64 15 42 ad 42 0d 43 ad 66 1d 43 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 94 86 60 6e b5 86 61 6e d6 86 62 6e f7 86 63 6e 40 05 44 ad 64 15 44 ad 42 0d 45 ad 66 1d 45 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 18 87 60 6e 39 87 61 6e 5a 87 62 6e 7b 87 63 6e 40 05 46 ad 64 15 46 ad 42 0d 47 ad 66 1d 47 ad 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 9c 87 60 6e bd 87 61 6e de 87 62 6e ff 87 63 6e 29 09 00 f1 0a f9 ff 54 3f 05 00 b1 a1 03 00 54 0a 01 40 f9 4a 01 07 8b 40 81 80 f9 40 c1 80 f9 40 05 40 ad 42 0d 41 ad 44 15 42 ad 46 1d 43 ad 10 86 60 6e 31 86 61 6e 52 86 62 6e 73 86 63 6e 94 86 64 6e b5 86 65 6e d6 86 66 6e f7 86 67 6e 40 05 44 ad 42 0d 45 ad 44 15 46 ad 46 1d 47 ad 18 87 60 6e 39 87 61 6e 5a 87 62 6e 7b 87 63 6e 9c 87 64 6e bd 87 65 6e de 87 66 6e ff 87 67 6e 10 44 00 ad 12 4c 01 ad 14 54 02 ad 16 5c 03 ad 18 64 04 ad 1a 6c 05 ad 1c 74 06 ad 1e 7c 07 ad 00 00 04 91 21 00 04 91 e7 00 04 91 42 00 02 d1 36 ff ff 17 5f 00 01 f1 4b 05 00 54 30 24 df 4c 34 24 df 4c e8 03 03 aa e9 03 04 aa e9 01 00 b4 0a 85 40 f8 4a 01 07 8b 40 25 df 4c 44 25 40 4c 10 86 60 4e 31 86 61 4e 52 86 62 4e 73 86 63 4e 94 86 64 4e b5 86 65 4e d6 86 66 4e f7 86 67 4e 29 05 00 f1 61 fe ff 54 e8 03 05 aa e9 03 06 aa e9 01 00 b4 0a 85 40 f8 4a 01 07 8b 40 25 df 4c 44 25 40 4c 10 86 60 6e 31 86 61 6e 52 86 62 6e 73 86 63 6e 94 86 64 6e b5 86 65 6e d6 86 66 6e f7 86 67 6e 29 05 00 f1 61 fe ff 54 10 24 9f 4c 14 24 9f 4c e7 00 02 91 42 00 01 d1 d6 ff ff 17 c2 02 00 b4 2b 24 40 78 e8 03 03 aa e9 03 04 aa c9 00 00 b4 0a 85 40 f8 4c 69 67 78 6b 01 0c 0b 29 05 00 f1 81 ff ff 54 e8 03 05 aa e9 03 06 aa c9 00 00 b4 0a 85 40 f8 4c 69 67 78 6b 01 0c 4b 29 05 00 f1 81 ff ff 54 0b 24 00 78 e7 08 00 91 42 04 00 d1 eb ff ff 17 00 00 80 d2 02 00 00 14 00 00 80 92' end
        Y.simd_call_arm('rows_neon',rows_neon);return
      end
      generate({'call','__t_satırlar_i16_düz',e[3],type='i64'});return
    end
    if special=='indis4_u8' then
      local wide_done
      if not arm and instruction=='auto' then
        local fallback,done=label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        generate({'call','__t_indis4_düz',e[3],type='i64'});mark(done)
        if wide_done then mark(wide_done) end;return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw') then
        Y.args_push(e)
        local indis4_avx2='48 8b 4c 24 30 4c 8b 4c 24 20 48 8b 54 24 10 4c 8b 04 24 4d 85 c9 0f 8c c7 00 00 00 49 f7 c1 03 00 00 00 0f 85 ba 00 00 00 49 81 f9 00 00 04 00 0f 8f ad 00 00 00 4d 31 db c5 e1 ef db c5 d9 76 e4 c5 d9 71 d4 0f c5 d9 71 f4 03 c5 d5 ef ed 49 83 f9 20 7c 5b c5 d5 76 01 c5 fc 50 c0 35 ff 00 00 00 c1 e0 04 c4 c1 61 fd 14 00 c4 a1 7a 7f 14 5a c1 e8 04 41 89 c2 41 d1 ea 41 83 e2 55 44 29 d0 41 89 c2 41 c1 ea 02 41 83 e2 33 83 e0 33 44 01 d0 41 89 c2 41 c1 ea 04 44 01 d0 83 e0 0f 49 01 c3 c5 e1 fd dc 48 83 c1 20 49 83 e9 20 eb 9f 4c 8b 54 24 20 4d 29 ca 49 c1 ea 02 4d 85 c9 74 1d 66 46 89 14 5a 31 c0 83 39 00 0f 95 c0 49 01 c3 49 ff c2 48 83 c1 04 49 83 e9 04 75 e3 4c 89 d8 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 40'

        if Y.x64_popcnt then indis4_avx2='48 8b 4c 24 30 4c 8b 4c 24 20 48 8b 54 24 10 4c 8b 04 24 4d 85 c9 0f 8c 9d 00 00 00 49 f7 c1 03 00 00 00 0f 85 90 00 00 00 49 81 f9 00 00 04 00 0f 8f 83 00 00 00 4d 31 db c5 e1 ef db c5 d9 76 e4 c5 d9 71 d4 0f c5 d9 71 f4 03 c5 d5 ef ed 49 83 f9 20 7c 31 c5 d5 76 01 c5 fc 50 c0 35 ff 00 00 00 c1 e0 04 c4 c1 61 fd 14 00 c4 a1 7a 7f 14 5a f3 0f b8 c0 49 01 c3 c5 e1 fd dc 48 83 c1 20 49 83 e9 20 eb c9 4c 8b 54 24 20 4d 29 ca 49 c1 ea 02 4d 85 c9 74 1d 66 46 89 14 5a 31 c0 83 39 00 0f 95 c0 49 01 c3 49 ff c2 48 83 c1 04 49 83 e9 04 75 e3 4c 89 d8 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 40' end
        hex(indis4_avx2);if wide_done then mark(wide_done) end;return
      end
      if arm and instruction=='neon' then
        if not e.yb_hazir then
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        local indices_neon='3f 00 00 f1 cb 05 00 54 3f 04 40 f2 81 05 00 54 3f 00 41 f1 4c 05 00 54 e5 03 03 aa 03 00 80 d2 04 00 80 d2 64 05 00 9c 05 84 00 4f 06 85 00 4f 3f 80 00 f1 eb 02 00 54 00 a8 df 4c 00 8c a0 4e 21 8c a1 4e 02 28 61 0e 22 28 61 4e 42 1c 24 4e 42 b8 71 4e 46 3c 02 0e c0 00 27 1e 00 58 20 0e 00 b8 31 0e 07 3c 01 0e c6 ec 7c d3 a2 68 e6 3c 42 84 65 4e 48 04 03 8b 02 01 80 3d 63 00 07 8b 84 20 00 91 a5 84 66 4e 21 80 00 d1 e9 ff ff 17 21 01 00 b4 06 44 40 b8 48 04 03 8b 04 01 00 79 df 00 00 71 63 04 83 9a 84 04 00 91 21 10 00 d1 f8 ff ff 17 e0 03 03 aa 0a 00 00 14 00 00 80 92 08 00 00 14 1f 20 03 d5 1f 20 03 d5 1f 20 03 d5 01 00 02 00 04 00 08 00 10 00 20 00 40 00 80 00'
        hex(indices_neon);return
      end
      generate({'call','__t_indis4_düz',e[3],type='i64'});return
    end
    if special=='satır_çarp_kırp_indis4_i8_i16_u8' then

      local wide_done
      if arm and instruction=='neon' then
        if not e.yb_hazir then
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        local satir_carp_kirp_indis4_neon='5f 00 00 f1 6b 30 00 54 5f 04 40 f2 21 30 00 54 5f 00 10 f1 ec 2f 00 54 bf 00 00 f1 ab 2f 00 54 bf 40 40 f1 6c 2f 00 54 ae 08 42 8b df 41 40 f1 0c 2f 00 54 ff 00 00 f1 cb 2e 00 54 0e 00 80 d2 42 2e 00 b4 5f 00 01 f1 00 08 00 54 5f 00 02 f1 00 13 00 54 28 04 02 8b ec 03 02 aa 0d 00 80 d2 d0 2d 00 9c b1 0c 02 4e 12 85 00 4f 5f 80 00 f1 eb 28 00 54 34 54 c1 ac 36 5c c1 ac 18 65 c1 ac 1a 6d c1 ac e9 03 06 aa ea 03 07 aa 0a 02 00 b4 2b 85 40 f8 6b 01 0d 8b 60 05 40 ad 71 01 0c 8b 22 0e 40 ad 94 12 20 0e b5 12 20 4e d6 12 21 0e f7 12 21 4e 18 13 22 0e 39 13 22 4e 5a 13 23 0e 7b 13 23 4e 4a 05 00 f1 41 fe ff 54 80 2a 21 2e a1 2a 21 2e 02 2b 21 2e 23 2b 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e c4 2a 21 2e e5 2a 21 2e 42 2b 21 2e 63 2b 21 2e 84 c0 22 2e a5 c0 23 2e 84 58 05 4e 00 10 81 ac 00 8c a0 4e 84 8c a4 4e 02 18 44 4e 42 1c 30 4e 42 b8 71 4e 4f 3c 02 0e f0 1d 00 12 83 78 f0 3c 63 84 71 4e 71 04 0e 8b 23 02 80 3d ce 21 4f 8b 31 86 72 4e ad 81 00 91 42 80 00 d1 ca ff ff 17 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 44 ad 3a 6c 45 ad 3c 74 46 ad 3e 7c 47 ad 07 03 00 b4 cb 84 40 f8 60 05 40 ad 62 0d 41 ad 64 15 42 ad 66 1d 43 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e e7 04 00 f1 41 fd ff 54 87 22 00 9c a6 0c 02 4e 00 2a 21 2e 21 2a 21 2e 02 2b 21 2e 23 2b 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e 44 2a 21 2e 65 2a 21 2e 42 2b 21 2e 63 2b 21 2e 84 c0 22 2e a5 c0 23 2e 84 58 05 4e 00 10 00 ad 00 8c a0 4e 84 8c a4 4e 10 18 44 4e 10 1e 27 4e 10 ba 71 4e 0f 3e 02 0e 80 2a 21 2e a1 2a 21 2e 82 2b 21 2e a3 2b 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e c4 2a 21 2e e5 2a 21 2e c2 2b 21 2e e3 2b 21 2e 84 c0 22 2e a5 c0 23 2e 84 58 05 4e 00 10 01 ad 00 8c a0 4e 84 8c a4 4e 11 18 44 4e 31 1e 27 4e 31 ba 71 4e 2b 3e 02 0e f0 1d 00 12 83 78 f0 3c 6c 1d 00 12 82 78 ec 3c 12 85 00 4f 63 84 66 4e c6 84 72 4e 63 00 80 3d ee fd 48 d3 42 84 66 4e 71 04 0e 8b 22 02 80 3d c0 21 4b 8b df 00 00 14 30 44 40 ad 32 4c 41 ad 34 54 42 ad 36 5c 43 ad 38 64 48 ad 3a 6c 49 ad 3c 74 4a ad 3e 7c 4b ad e9 03 06 aa ea 03 07 aa 0a 03 00 b4 2b 85 40 f8 60 05 40 ad 62 0d 41 ad 64 15 44 ad 66 1d 45 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e 4a 05 00 f1 41 fd ff 54 07 17 00 9c a6 0c 02 4e 00 2a 21 2e 21 2a 21 2e 02 2b 21 2e 23 2b 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e 44 2a 21 2e 65 2a 21 2e 42 2b 21 2e 63 2b 21 2e 84 c0 22 2e a5 c0 23 2e 84 58 05 4e 00 10 00 ad 00 8c a0 4e 84 8c a4 4e 10 18 44 4e 10 1e 27 4e 10 ba 71 4e 0f 3e 02 0e 80 2a 21 2e a1 2a 21 2e 82 2b 21 2e a3 2b 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e c4 2a 21 2e e5 2a 21 2e c2 2b 21 2e e3 2b 21 2e 84 c0 22 2e a5 c0 23 2e 84 58 05 4e 00 10 01 ad 00 8c a0 4e 84 8c a4 4e 11 18 44 4e 31 1e 27 4e 31 ba 71 4e 2b 3e 02 0e f0 1d 00 12 83 78 f0 3c 6c 1d 00 12 82 78 ec 3c 12 85 00 4f 63 84 66 4e c6 84 72 4e 63 00 80 3d ee fd 48 d3 42 84 66 4e 71 04 0e 8b 22 02 80 3d ce 21 4b 8b 30 44 44 ad 32 4c 45 ad 34 54 46 ad 36 5c 47 ad 38 64 4c ad 3a 6c 4d ad 3c 74 4e ad 3e 7c 4f ad 07 03 00 b4 cb 84 40 f8 60 05 42 ad 62 0d 43 ad 64 15 46 ad 66 1d 47 ad 10 12 20 0e 31 12 20 4e 52 12 21 0e 73 12 21 4e 94 12 22 0e b5 12 22 4e d6 12 23 0e f7 12 23 4e 18 13 24 0e 39 13 24 4e 5a 13 25 0e 7b 13 25 4e 9c 13 26 0e bd 13 26 4e de 13 27 0e ff 13 27 4e e7 04 00 f1 41 fd ff 54 e7 0b 00 9c a5 40 00 91 a6 0c 02 4e 00 2a 21 2e 21 2a 21 2e 02 2b 21 2e 23 2b 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e 44 2a 21 2e 65 2a 21 2e 42 2b 21 2e 63 2b 21 2e 84 c0 22 2e a5 c0 23 2e 84 58 05 4e 00 10 02 ad 00 8c a0 4e 84 8c a4 4e 10 18 44 4e 10 1e 27 4e 10 ba 71 4e 0f 3e 02 0e 80 2a 21 2e a1 2a 21 2e 82 2b 21 2e a3 2b 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e c4 2a 21 2e e5 2a 21 2e c2 2b 21 2e e3 2b 21 2e 84 c0 22 2e a5 c0 23 2e 84 58 05 4e 00 10 03 ad 00 8c a0 4e 84 8c a4 4e 11 18 44 4e 31 1e 27 4e 31 ba 71 4e 2b 3e 02 0e f0 1d 00 12 83 78 f0 3c 6c 1d 00 12 82 78 ec 3c 12 85 00 4f 63 84 66 4e c6 84 72 4e 71 04 0e 8b 23 02 80 3d ce 21 4f 8b 42 84 66 4e 71 04 0e 8b 22 02 80 3d c0 21 4b 8b 28 00 00 14 e2 03 00 b4 25 3e 02 0e 20 84 40 fc 01 85 40 fc e9 03 06 aa ea 03 07 aa 6a 01 00 b4 2b 85 40 f8 6b 01 0d 8b 62 01 40 bd 63 69 6c bc 42 a4 08 0f 63 a4 08 0f 00 84 62 0e 21 84 63 0e 4a 05 00 f1 e1 fe ff 54 00 28 21 2e 21 28 21 2e 00 c0 21 2e 00 84 08 0f 00 44 00 bc 0f 00 26 1e 71 04 0e 8b 25 02 00 79 ff 01 00 71 ce 05 8e 9a a5 04 00 91 ad 11 00 91 42 10 00 f1 81 fc ff 54 e0 03 0e aa 07 00 00 14 00 00 80 92 05 00 00 14 01 01 02 01 04 01 08 01 10 01 20 01 40 01 80 01'
        Y.simd_call_arm('satir_carp_kirp_indis4_neon',satir_carp_kirp_indis4_neon);return
      end
      if not arm and (instruction=='avx512bw' or (instruction=='auto' and Y.avx512_auto)) then

        local satir_carp_kirp_indis4_avx512bw='48 8b 54 24 50 48 85 d2 0f 8c dc 07 00 00 48 f7 c2 03 00 00 00 0f 85 cf 07 00 00 48 81 fa 00 04 00 00 0f 8f c2 07 00 00 48 8b 44 24 20 48 85 c0 0f 8c b4 07 00 00 48 3d 00 00 01 00 0f 8f a8 07 00 00 48 89 d1 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 91 07 00 00 48 83 3c 24 00 0f 8c 86 07 00 00 48 85 d2 0f 84 79 07 00 00 48 83 fa 40 0f 84 08 02 00 00 48 81 fa 80 00 00 00 0f 84 95 03 00 00 48 8b 4c 24 60 4c 8d 14 51 48 89 54 24 20 4c 89 d2 4c 8b 54 24 40 45 31 db c5 f9 6e e8 c4 e2 79 79 ed c5 fa 6f 25 4f 07 00 00 62 a1 5d 40 ef e4 b8 ff 00 00 00 62 e2 7d 48 7b e8 62 e1 fe 48 6f 35 44 07 00 00 48 83 7c 24 20 40 0f 8c 2c 06 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 12 62 e1 ff 48 6f 5a 01 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 53 4c 89 54 24 60 4c 8b 54 24 50 49 8b 00 4c 01 d8 62 62 7d 48 20 00 62 62 7d 48 20 48 01 4c 01 d0 62 62 7d 48 20 10 62 62 7d 48 20 58 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 81 6d 40 fd d2 62 81 65 40 fd db 49 83 c0 08 49 ff c9 75 bc 4c 8b 54 24 60 62 a1 7d 40 ee c4 62 a1 75 40 ee cc 62 a1 6d 40 ee d4 62 a1 65 40 ee dc 62 a1 7d 40 ea c5 62 a1 75 40 ea cd 62 a1 6d 40 ea d5 62 a1 65 40 ea dd 62 a1 7d 40 d5 c2 62 a1 75 40 d5 cb 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 cd 40 36 c0 4c 8b 44 24 70 62 d1 fe 48 7f 00 49 83 c0 40 4c 89 44 24 70 62 f2 7d 48 27 c8 c5 f8 93 c1 4c 8b 44 24 30 44 0f b6 c8 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 44 0f b6 c8 48 89 54 24 60 44 89 ca d1 ea 83 e2 55 41 29 d1 44 89 ca c1 ea 02 83 e2 33 41 83 e1 33 41 01 d1 44 89 ca c1 ea 04 41 01 d1 41 83 e1 0f 48 8b 54 24 60 4f 8d 14 4a c5 d1 fd ec c1 e8 08 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 c5 d1 fd ec 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 83 c3 40 48 83 6c 24 20 40 e9 4a fe ff ff 48 8b 4c 24 60 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 c5 f9 6e e8 c4 e2 79 79 ed 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3f 49 8b 00 62 62 7d 48 20 00 62 62 7d 48 20 48 01 62 62 7d 48 20 50 02 62 62 7d 48 20 58 03 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 81 6d 40 fd d2 62 81 65 40 fd db 49 83 c0 08 49 ff c9 75 c1 62 a1 5d 40 ef e4 b8 ff 00 00 00 62 e2 7d 48 7b e8 62 e1 fe 48 6f 35 fd 04 00 00 62 a1 7d 40 ee c4 62 a1 75 40 ee cc 62 a1 6d 40 ee d4 62 a1 65 40 ee dc 62 a1 7d 40 ea c5 62 a1 75 40 ea cd 62 a1 6d 40 ea d5 62 a1 65 40 ea dd 62 a1 7d 40 d5 c2 62 a1 75 40 d5 cb 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 cd 40 36 c0 4c 8b 5c 24 70 62 d1 fe 48 7f 03 62 f2 7d 48 27 c8 c5 f8 93 c1 4c 8b 54 24 40 4c 8b 44 24 30 44 0f b6 c8 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 44 0f b6 c8 44 89 ca d1 ea 83 e2 55 41 29 d1 44 89 ca c1 ea 02 83 e2 33 41 83 e1 33 41 01 d1 44 89 ca c1 ea 04 41 01 d1 41 83 e1 0f 4f 8d 14 4a c5 d1 fd 2d 2d 04 00 00 c1 e8 08 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 e9 c0 03 00 00 48 8b 4c 24 60 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 e1 ff 48 6f 61 04 62 e1 ff 48 6f 69 05 62 e1 ff 48 6f 71 06 62 e1 ff 48 6f 79 07 c5 f9 6e e8 c4 e2 79 79 ed 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 73 49 8b 00 62 62 7d 48 20 00 62 62 7d 48 20 48 01 62 62 7d 48 20 50 02 62 62 7d 48 20 58 03 62 62 7d 48 20 60 04 62 62 7d 48 20 68 05 62 62 7d 48 20 70 06 62 62 7d 48 20 78 07 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 81 6d 40 fd d2 62 81 65 40 fd db 62 81 5d 40 fd e4 62 81 55 40 fd ed 62 81 4d 40 fd f6 62 81 45 40 fd ff 49 83 c0 08 49 ff c9 75 8d 62 01 3d 40 ef c0 b8 ff 00 00 00 62 62 7d 48 7b c8 62 61 fe 48 6f 15 13 03 00 00 62 81 7d 40 ee c0 62 81 75 40 ee c8 62 81 5d 40 ee e0 62 81 55 40 ee e8 62 81 7d 40 ea c1 62 81 75 40 ea c9 62 81 5d 40 ea e1 62 81 55 40 ea e9 62 a1 7d 40 d5 c4 62 a1 75 40 d5 cd 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 ad 40 36 c0 4c 8b 5c 24 70 62 d1 fe 48 7f 03 62 f2 7d 48 27 c8 c5 f8 93 c1 4c 8b 54 24 40 4c 8b 44 24 30 44 0f b6 c8 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 44 0f b6 c8 44 89 ca d1 ea 83 e2 55 41 29 d1 44 89 ca c1 ea 02 83 e2 33 41 83 e1 33 41 01 d1 44 89 ca c1 ea 04 41 01 d1 41 83 e1 0f 4f 8d 14 4a c5 d1 fd 2d 43 02 00 00 c1 e8 08 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 c5 d1 fd 2d f7 01 00 00 62 81 6d 40 ee d0 62 81 65 40 ee d8 62 81 4d 40 ee f0 62 81 45 40 ee f8 62 81 6d 40 ea d1 62 81 65 40 ea d9 62 81 4d 40 ea f1 62 81 45 40 ea f9 62 a1 6d 40 d5 d6 62 a1 65 40 d5 df 62 b1 6d 40 71 d2 08 62 b1 65 40 71 d3 08 62 b1 6d 40 67 c3 62 f2 ad 40 36 c0 62 d1 fe 48 7f 43 01 62 f2 7d 48 27 c8 c5 f8 93 c1 44 0f b6 c8 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 44 0f b6 c8 44 89 ca d1 ea 83 e2 55 41 29 d1 44 89 ca c1 ea 02 83 e2 33 41 83 e1 33 41 01 d1 44 89 ca c1 ea 04 41 01 d1 41 83 e1 0f 4f 8d 14 4a c5 d1 fd 2d 45 01 00 00 c1 e8 08 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 e9 d8 00 00 00 48 83 7c 24 20 00 0f 84 cc 00 00 00 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 c5 f9 7e e8 0f b7 c0 48 89 44 24 30 c5 fa 7e 01 c5 fa 7e 0a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3a 4c 89 54 24 60 4c 8b 54 24 50 49 8b 00 4c 01 d8 c5 f9 6e 10 c4 e2 79 20 d2 c5 f9 fd c2 c4 a1 79 6e 14 10 c4 e2 79 20 d2 c5 f1 fd ca 49 83 c0 08 49 ff c9 75 d5 4c 8b 54 24 60 c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 4c 8b 44 24 70 41 89 00 49 83 c0 04 4c 89 44 24 70 44 8b 4c 24 30 66 45 89 0a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 ff 44 24 30 48 83 c1 08 48 83 c2 08 49 83 c3 04 48 83 6c 24 20 04 0f 85 4d ff ff ff 4c 89 d0 48 2b 44 24 40 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00 eb 50 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00 00 00 00 00 00 00 00 00 02 00 00 00 00 00 00 00 04 00 00 00 00 00 00 00 06 00 00 00 00 00 00 00 01 00 00 00 00 00 00 00 03 00 00 00 00 00 00 00 05 00 00 00 00 00 00 00 07 00 00 00 00 00 00 00'
        if Y.x64_popcnt then satir_carp_kirp_indis4_avx512bw='48 8b 54 24 50 48 85 d2 0f 8c 9a 06 00 00 48 f7 c2 03 00 00 00 0f 85 8d 06 00 00 48 81 fa 00 04 00 00 0f 8f 80 06 00 00 48 8b 44 24 20 48 85 c0 0f 8c 72 06 00 00 48 3d 00 00 01 00 0f 8f 66 06 00 00 48 89 d1 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 4f 06 00 00 48 83 3c 24 00 0f 8c 44 06 00 00 48 85 d2 0f 84 37 06 00 00 48 83 fa 40 0f 84 b0 01 00 00 48 81 fa 80 00 00 00 0f 84 ef 02 00 00 48 8b 4c 24 60 4c 8d 14 51 48 89 54 24 20 4c 89 d2 4c 8b 54 24 40 45 31 db c5 f9 6e e8 c4 e2 79 79 ed c5 fa 6f 25 0d 06 00 00 62 a1 5d 40 ef e4 b8 ff 00 00 00 62 e2 7d 48 7b e8 62 e1 fe 48 6f 35 02 06 00 00 48 83 7c 24 20 40 0f 8c ea 04 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 12 62 e1 ff 48 6f 5a 01 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 53 4c 89 54 24 60 4c 8b 54 24 50 49 8b 00 4c 01 d8 62 62 7d 48 20 00 62 62 7d 48 20 48 01 4c 01 d0 62 62 7d 48 20 10 62 62 7d 48 20 58 01 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 81 6d 40 fd d2 62 81 65 40 fd db 49 83 c0 08 49 ff c9 75 bc 4c 8b 54 24 60 62 a1 7d 40 ee c4 62 a1 75 40 ee cc 62 a1 6d 40 ee d4 62 a1 65 40 ee dc 62 a1 7d 40 ea c5 62 a1 75 40 ea cd 62 a1 6d 40 ea d5 62 a1 65 40 ea dd 62 a1 7d 40 d5 c2 62 a1 75 40 d5 cb 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 cd 40 36 c0 4c 8b 44 24 70 62 d1 fe 48 7f 00 49 83 c0 40 4c 89 44 24 70 62 f2 7d 48 27 c8 c5 f8 93 c1 4c 8b 44 24 30 44 0f b6 c8 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 45 0f b8 c9 4f 8d 14 4a c5 d1 fd ec c1 e8 08 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 c5 d1 fd ec 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 83 c3 40 48 83 6c 24 20 40 e9 a2 fe ff ff 48 8b 4c 24 60 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 c5 f9 6e e8 c4 e2 79 79 ed 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3f 49 8b 00 62 62 7d 48 20 00 62 62 7d 48 20 48 01 62 62 7d 48 20 50 02 62 62 7d 48 20 58 03 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 81 6d 40 fd d2 62 81 65 40 fd db 49 83 c0 08 49 ff c9 75 c1 62 a1 5d 40 ef e4 b8 ff 00 00 00 62 e2 7d 48 7b e8 62 e1 fe 48 6f 35 13 04 00 00 62 a1 7d 40 ee c4 62 a1 75 40 ee cc 62 a1 6d 40 ee d4 62 a1 65 40 ee dc 62 a1 7d 40 ea c5 62 a1 75 40 ea cd 62 a1 6d 40 ea d5 62 a1 65 40 ea dd 62 a1 7d 40 d5 c2 62 a1 75 40 d5 cb 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 cd 40 36 c0 4c 8b 5c 24 70 62 d1 fe 48 7f 03 62 f2 7d 48 27 c8 c5 f8 93 c1 4c 8b 54 24 40 4c 8b 44 24 30 44 0f b6 c8 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 45 0f b8 c9 4f 8d 14 4a c5 d1 fd 2d 6a 03 00 00 c1 e8 08 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 e9 24 03 00 00 48 8b 4c 24 60 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 e1 ff 48 6f 61 04 62 e1 ff 48 6f 69 05 62 e1 ff 48 6f 71 06 62 e1 ff 48 6f 79 07 c5 f9 6e e8 c4 e2 79 79 ed 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 73 49 8b 00 62 62 7d 48 20 00 62 62 7d 48 20 48 01 62 62 7d 48 20 50 02 62 62 7d 48 20 58 03 62 62 7d 48 20 60 04 62 62 7d 48 20 68 05 62 62 7d 48 20 70 06 62 62 7d 48 20 78 07 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 81 6d 40 fd d2 62 81 65 40 fd db 62 81 5d 40 fd e4 62 81 55 40 fd ed 62 81 4d 40 fd f6 62 81 45 40 fd ff 49 83 c0 08 49 ff c9 75 8d 62 01 3d 40 ef c0 b8 ff 00 00 00 62 62 7d 48 7b c8 62 61 fe 48 6f 15 77 02 00 00 62 81 7d 40 ee c0 62 81 75 40 ee c8 62 81 5d 40 ee e0 62 81 55 40 ee e8 62 81 7d 40 ea c1 62 81 75 40 ea c9 62 81 5d 40 ea e1 62 81 55 40 ea e9 62 a1 7d 40 d5 c4 62 a1 75 40 d5 cd 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 ad 40 36 c0 4c 8b 5c 24 70 62 d1 fe 48 7f 03 62 f2 7d 48 27 c8 c5 f8 93 c1 4c 8b 54 24 40 4c 8b 44 24 30 44 0f b6 c8 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 45 0f b8 c9 4f 8d 14 4a c5 d1 fd 2d ce 01 00 00 c1 e8 08 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 c5 d1 fd 2d a9 01 00 00 62 81 6d 40 ee d0 62 81 65 40 ee d8 62 81 4d 40 ee f0 62 81 45 40 ee f8 62 81 6d 40 ea d1 62 81 65 40 ea d9 62 81 4d 40 ea f1 62 81 45 40 ea f9 62 a1 6d 40 d5 d6 62 a1 65 40 d5 df 62 b1 6d 40 71 d2 08 62 b1 65 40 71 d3 08 62 b1 6d 40 67 c3 62 f2 ad 40 36 c0 62 d1 fe 48 7f 43 01 62 f2 7d 48 27 c8 c5 f8 93 c1 44 0f b6 c8 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 45 0f b8 c9 4f 8d 14 4a c5 d1 fd 2d 1e 01 00 00 c1 e8 08 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 e9 d8 00 00 00 48 83 7c 24 20 00 0f 84 cc 00 00 00 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 c5 f9 7e e8 0f b7 c0 48 89 44 24 30 c5 fa 7e 01 c5 fa 7e 0a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3a 4c 89 54 24 60 4c 8b 54 24 50 49 8b 00 4c 01 d8 c5 f9 6e 10 c4 e2 79 20 d2 c5 f9 fd c2 c4 a1 79 6e 14 10 c4 e2 79 20 d2 c5 f1 fd ca 49 83 c0 08 49 ff c9 75 d5 4c 8b 54 24 60 c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 4c 8b 44 24 70 41 89 00 49 83 c0 04 4c 89 44 24 70 44 8b 4c 24 30 66 45 89 0a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 ff 44 24 30 48 83 c1 08 48 83 c2 08 49 83 c3 04 48 83 6c 24 20 04 0f 85 4d ff ff ff 4c 89 d0 48 2b 44 24 40 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00 eb 50 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00 00 00 00 00 00 00 00 00 02 00 00 00 00 00 00 00 04 00 00 00 00 00 00 00 06 00 00 00 00 00 00 00 01 00 00 00 00 00 00 00 03 00 00 00 00 00 00 00 05 00 00 00 00 00 00 00 07 00 00 00 00 00 00 00' end
        local satir_carp_kirp_indis4_vbmi2='48 8b 54 24 50 48 85 d2 0f 8c db 05 00 00 48 f7 c2 03 00 00 00 0f 85 ce 05 00 00 48 81 fa 00 04 00 00 0f 8f c1 05 00 00 48 8b 44 24 20 48 85 c0 0f 8c b3 05 00 00 48 3d 00 00 01 00 0f 8f a7 05 00 00 48 89 d1 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 90 05 00 00 48 83 3c 24 00 0f 8c 85 05 00 00 48 85 d2 0f 84 78 05 00 00 48 83 fa 40 0f 84 88 01 00 00 48 81 fa 80 00 00 00 0f 84 92 02 00 00 48 8b 4c 24 60 4c 8d 14 51 48 89 54 24 20 4c 89 d2 4c 8b 54 24 40 45 31 db 62 e2 7d 28 7b f8 62 e1 45 20 fd 3d 4f 05 00 00 b8 10 00 00 00 62 62 7d 28 7b c0 62 a1 5d 40 ef e4 b8 ff 00 00 00 62 e2 7d 48 7b e8 62 e1 fe 48 6f 35 49 05 00 00 48 83 7c 24 20 40 0f 8c 1f 04 00 00 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 12 62 e1 ff 48 6f 5a 01 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 53 4c 89 54 24 60 4c 8b 54 24 50 49 8b 00 4c 01 d8 62 62 7d 48 20 08 62 62 7d 48 20 50 01 4c 01 d0 62 62 7d 48 20 18 62 62 7d 48 20 60 01 62 81 7d 40 fd c1 62 81 75 40 fd ca 62 81 6d 40 fd d3 62 81 65 40 fd dc 49 83 c0 08 49 ff c9 75 bc 4c 8b 54 24 60 62 a1 7d 40 ee c4 62 a1 75 40 ee cc 62 a1 6d 40 ee d4 62 a1 65 40 ee dc 62 a1 7d 40 ea c5 62 a1 75 40 ea cd 62 a1 6d 40 ea d5 62 a1 65 40 ea dd 62 a1 7d 40 d5 c2 62 a1 75 40 d5 cb 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 cd 40 36 c0 4c 8b 44 24 70 62 d1 fe 48 7f 00 49 83 c0 40 4c 89 44 24 70 62 f2 7d 48 27 c8 62 c2 fd 29 63 3a c5 f8 93 c1 f3 0f b8 c0 4d 8d 14 42 62 81 45 20 fd f8 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 83 c3 40 48 83 6c 24 20 40 e9 d4 fe ff ff 48 8b 4c 24 60 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 e2 7d 28 7b f8 62 e1 45 20 fd 3d cd 03 00 00 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3f 49 8b 00 62 62 7d 48 20 08 62 62 7d 48 20 50 01 62 62 7d 48 20 58 02 62 62 7d 48 20 60 03 62 81 7d 40 fd c1 62 81 75 40 fd ca 62 81 6d 40 fd d3 62 81 65 40 fd dc 49 83 c0 08 49 ff c9 75 c1 62 a1 5d 40 ef e4 b8 ff 00 00 00 62 e2 7d 48 7b e8 62 e1 fe 48 6f 35 85 03 00 00 62 a1 7d 40 ee c4 62 a1 75 40 ee cc 62 a1 6d 40 ee d4 62 a1 65 40 ee dc 62 a1 7d 40 ea c5 62 a1 75 40 ea cd 62 a1 6d 40 ea d5 62 a1 65 40 ea dd 62 a1 7d 40 d5 c2 62 a1 75 40 d5 cb 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 cd 40 36 c0 4c 8b 5c 24 70 62 d1 fe 48 7f 03 62 f2 7d 48 27 c8 4c 8b 54 24 40 62 c2 fd 29 63 3a c5 f8 93 c1 f3 0f b8 c0 e9 da 02 00 00 48 8b 4c 24 60 62 e1 ff 48 6f 01 62 e1 ff 48 6f 49 01 62 e1 ff 48 6f 51 02 62 e1 ff 48 6f 59 03 62 e1 ff 48 6f 61 04 62 e1 ff 48 6f 69 05 62 e1 ff 48 6f 71 06 62 e1 ff 48 6f 79 07 62 f2 7d 28 7b c0 c5 fd fd 05 9c 02 00 00 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 73 49 8b 00 62 62 7d 48 20 00 62 62 7d 48 20 48 01 62 62 7d 48 20 50 02 62 62 7d 48 20 58 03 62 62 7d 48 20 60 04 62 62 7d 48 20 68 05 62 62 7d 48 20 70 06 62 62 7d 48 20 78 07 62 81 7d 40 fd c0 62 81 75 40 fd c9 62 81 6d 40 fd d2 62 81 65 40 fd db 62 81 5d 40 fd e4 62 81 55 40 fd ed 62 81 4d 40 fd f6 62 81 45 40 fd ff 49 83 c0 08 49 ff c9 75 8d 62 01 3d 40 ef c0 b8 ff 00 00 00 62 62 7d 48 7b c8 62 61 fe 48 6f 15 20 02 00 00 62 81 7d 40 ee c0 62 81 75 40 ee c8 62 81 5d 40 ee e0 62 81 55 40 ee e8 62 81 7d 40 ea c1 62 81 75 40 ea c9 62 81 5d 40 ea e1 62 81 55 40 ea e9 62 a1 7d 40 d5 c4 62 a1 75 40 d5 cd 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c9 62 f2 ad 40 36 c9 4c 8b 5c 24 70 62 d1 fe 48 7f 0b 62 f2 75 48 27 c9 4c 8b 54 24 40 62 d2 fd 29 63 02 c5 f8 93 c1 f3 0f b8 c0 62 81 6d 40 ee d0 62 81 65 40 ee d8 62 81 4d 40 ee f0 62 81 45 40 ee f8 62 81 6d 40 ea d1 62 81 65 40 ea d9 62 81 4d 40 ea f1 62 81 45 40 ea f9 62 a1 6d 40 d5 d6 62 a1 65 40 d5 df 62 b1 6d 40 71 d2 08 62 b1 65 40 71 d3 08 62 b1 6d 40 67 d3 62 f2 ad 40 36 d2 62 d1 fe 48 7f 53 01 b9 10 00 00 00 62 f2 7d 28 7b d9 c5 fd fd c3 62 f2 6d 48 27 ca 62 d2 fd 29 63 04 42 c5 f8 93 c9 f3 0f b8 c9 01 c8 e9 f2 00 00 00 48 83 7c 24 20 00 0f 84 ce 00 00 00 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 62 e1 7d 08 7e f8 0f b7 c0 48 89 44 24 30 c5 fa 7e 01 c5 fa 7e 0a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3a 4c 89 54 24 60 4c 8b 54 24 50 49 8b 00 4c 01 d8 c5 f9 6e 10 c4 e2 79 20 d2 c5 f9 fd c2 c4 a1 79 6e 14 10 c4 e2 79 20 d2 c5 f1 fd ca 49 83 c0 08 49 ff c9 75 d5 4c 8b 54 24 60 c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 4c 8b 44 24 70 41 89 00 49 83 c0 04 4c 89 44 24 70 44 8b 4c 24 30 66 45 89 0a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 ff 44 24 30 48 83 c1 08 48 83 c2 08 49 83 c3 04 48 83 6c 24 20 04 0f 85 4d ff ff ff 4c 89 d0 48 2b 44 24 40 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00 eb 60 00 00 01 00 02 00 03 00 04 00 05 00 06 00 07 00 08 00 09 00 0a 00 0b 00 0c 00 0d 00 0e 00 0f 00 00 00 00 00 00 00 00 00 02 00 00 00 00 00 00 00 04 00 00 00 00 00 00 00 06 00 00 00 00 00 00 00 01 00 00 00 00 00 00 00 03 00 00 00 00 00 00 00 05 00 00 00 00 00 00 00 07 00 00 00 00 00 00 00'
        if Y.x64_popcnt then
          local no_vbmi2=label(); wide_done=label()
          H.x64_cpu_dal(8192,no_vbmi2)
          Y.simd_call_x64('satir_carp_kirp_indis4_vbmi2',satir_carp_kirp_indis4_vbmi2,e,128);jump(wide_done);mark(no_vbmi2)
        end
        if instruction=='avx512bw' then Y.simd_call_x64('satir_carp_kirp_indis4_avx512bw',satir_carp_kirp_indis4_avx512bw,e,128);if wide_done then mark(wide_done) end;return end
        local fallback=label(); if not wide_done then wide_done=label() end
        H.x64_cpu_dal(16,fallback)
        Y.simd_call_x64('satir_carp_kirp_indis4_avx512bw',satir_carp_kirp_indis4_avx512bw,e,128);jump(wide_done);mark(fallback)
      end
      if not arm and instruction=='auto' then
        local fallback,fallback2,done=label(),label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        H.x64_cpu_dal(2,fallback2)
        instruction='avx';generate(e);instruction='auto';jump(done);mark(fallback2)
        instruction='sse2';generate(e);instruction='auto';mark(done)
        if wide_done then mark(wide_done) end;return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512') then

        local satir_carp_kirp_indis4_avx2='48 8b 54 24 50 48 85 d2 0f 8c aa 04 00 00 48 f7 c2 03 00 00 00 0f 85 9d 04 00 00 48 81 fa 00 04 00 00 0f 8f 90 04 00 00 48 8b 44 24 20 48 85 c0 0f 8c 82 04 00 00 48 3d 00 00 01 00 0f 8f 76 04 00 00 48 89 d1 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 5f 04 00 00 48 83 3c 24 00 0f 8c 54 04 00 00 48 85 d2 0f 84 47 04 00 00 48 83 fa 40 0f 84 4f 01 00 00 48 8b 4c 24 60 48 89 54 24 60 48 8d 14 51 4c 8b 54 24 40 45 31 db 48 83 7c 24 60 20 0f 8c 4d 03 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 12 c5 fe 6f 5a 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3a 49 8b 00 4c 01 d8 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 fd fd c4 c5 f5 fd cd 48 03 44 24 50 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 ed fd d4 c5 e5 fd dd 49 83 c0 08 49 ff c9 75 c6 c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 ed ee d4 c5 f5 ee cc c5 e5 ee dc c5 fd ea c5 c5 ed ea d5 c5 f5 ea cd c5 e5 ea dd c5 fd d5 c2 c5 f5 d5 cb c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 4c 8b 44 24 70 c4 c1 7e 7f 00 49 83 c0 20 4c 89 44 24 70 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c4 e2 79 79 6c 24 20 4c 8b 44 24 30 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 48 83 44 24 20 08 48 83 c1 40 48 83 c2 40 49 83 c3 20 48 83 6c 24 60 20 e9 c7 fe ff ff 48 8b 4c 24 60 48 8b 54 24 70 4c 8b 54 24 40 4c 8b 5c 24 30 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 91 80 00 00 00 c5 fe 6f 99 a0 00 00 00 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 33 49 8b 00 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 fd fd c4 c5 f5 fd cd c4 e2 7d 20 60 40 c4 e2 7d 20 68 50 c5 ed fd d4 c5 e5 fd dd 49 83 c0 08 49 ff c9 75 cd c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 ed ee d4 c5 f5 ee cc c5 e5 ee dc c5 fd ea c5 c5 ed ea d5 c5 f5 ea cd c5 e5 ea dd c5 fd d5 c2 c5 f5 d5 cb c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c5 fe 7f 02 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c4 e2 79 79 6c 24 20 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 0b c4 c1 7a 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 c5 fe 6f 41 40 c5 fe 6f 49 60 c5 fe 6f 91 c0 00 00 00 c5 fe 6f 99 e0 00 00 00 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 34 49 8b 00 c4 e2 7d 20 60 20 c4 e2 7d 20 68 30 c5 fd fd c4 c5 f5 fd cd c4 e2 7d 20 60 60 c4 e2 7d 20 68 70 c5 ed fd d4 c5 e5 fd dd 49 83 c0 08 49 ff c9 75 cc c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 ed ee d4 c5 f5 ee cc c5 e5 ee dc c5 fd ea c5 c5 ed ea d5 c5 f5 ea cd c5 e5 ea dd c5 fd d5 c2 c5 f5 d5 cb c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c5 fe 7f 42 20 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 44 8b 44 24 20 41 83 c0 08 c4 c1 79 6e e8 c4 e2 79 79 ed 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 0b c4 c1 7a 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 e9 c1 00 00 00 48 83 7c 24 60 00 0f 84 b5 00 00 00 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 c5 fa 7e 01 c5 fa 7e 0a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 2e 49 8b 00 4c 01 d8 c5 f9 6e 10 c4 e2 79 20 d2 c5 f9 fd c2 48 03 44 24 50 c5 f9 6e 10 c4 e2 79 20 d2 c5 f1 fd ca 49 83 c0 08 49 ff c9 75 d2 c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 4c 8b 44 24 70 41 89 00 49 83 c0 04 4c 89 44 24 70 44 8b 4c 24 20 66 45 89 0a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 48 ff 44 24 20 48 83 c1 08 48 83 c2 08 49 83 c3 04 48 83 6c 24 60 04 0f 85 58 ff ff ff 4c 89 d0 48 2b 44 24 40 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00'
        if not windows then satir_carp_kirp_indis4_avx2='48 8b 54 24 50 48 85 d2 0f 8c 83 04 00 00 48 f7 c2 03 00 00 00 0f 85 76 04 00 00 48 81 fa 00 04 00 00 0f 8f 69 04 00 00 48 8b 44 24 20 48 85 c0 0f 8c 5b 04 00 00 48 3d 00 00 01 00 0f 8f 4f 04 00 00 48 89 d1 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 38 04 00 00 48 83 3c 24 00 0f 8c 2d 04 00 00 48 85 d2 0f 84 20 04 00 00 48 83 fa 40 0f 84 4f 01 00 00 48 8b 4c 24 60 48 89 54 24 60 48 8d 14 51 4c 8b 54 24 40 45 31 db 48 83 7c 24 60 20 0f 8c 26 03 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 12 c5 fe 6f 5a 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3a 49 8b 00 4c 01 d8 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 fd fd c4 c5 f5 fd cd 48 03 44 24 50 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 ed fd d4 c5 e5 fd dd 49 83 c0 08 49 ff c9 75 c6 c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 ed ee d4 c5 f5 ee cc c5 e5 ee dc c5 fd ea c5 c5 ed ea d5 c5 f5 ea cd c5 e5 ea dd c5 fd d5 c2 c5 f5 d5 cb c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 4c 8b 44 24 70 c4 c1 7e 7f 00 49 83 c0 20 4c 89 44 24 70 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c4 e2 79 79 6c 24 20 4c 8b 44 24 30 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 48 83 44 24 20 08 48 83 c1 40 48 83 c2 40 49 83 c3 20 48 83 6c 24 60 20 e9 c7 fe ff ff 48 8b 4c 24 60 48 8b 54 24 70 4c 8b 54 24 40 4c 8b 5c 24 30 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 7e 6f 81 80 00 00 00 c5 7e 6f 89 a0 00 00 00 c5 7e 6f 91 c0 00 00 00 c5 7e 6f 99 e0 00 00 00 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 5b 49 8b 00 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c4 e2 7d 20 70 20 c4 e2 7d 20 78 30 c5 fd fd c4 c5 f5 fd cd c5 ed fd d6 c5 e5 fd df c4 e2 7d 20 60 40 c4 e2 7d 20 68 50 c4 e2 7d 20 70 60 c4 e2 7d 20 78 70 c5 3d fd c4 c5 35 fd cd c5 2d fd d6 c5 25 fd df 49 83 c0 08 49 ff c9 75 a5 c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 3d ee c4 c5 f5 ee cc c5 35 ee cc c5 fd ea c5 c5 3d ea c5 c5 f5 ea cd c5 35 ea cd c5 bd d5 c0 c5 b5 d5 c9 c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c5 fe 7f 02 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c4 e2 79 79 74 24 20 41 89 c1 41 c1 e1 04 c4 81 49 fd 3c 0b c4 c1 7a 7f 3a 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 c5 ed ee d4 c5 2d ee d4 c5 e5 ee dc c5 25 ee dc c5 ed ea d5 c5 2d ea d5 c5 e5 ea dd c5 25 ea dd c5 ad d5 d2 c5 a5 d5 db c5 ed 71 d2 08 c5 e5 71 d3 08 c5 ed 67 d3 c4 e3 fd 00 d2 d8 c5 fe 7f 52 20 c5 ed 76 d4 c5 fc 50 c2 35 ff 00 00 00 44 8b 44 24 20 41 83 c0 08 c4 c1 79 6e f0 c4 e2 79 79 f6 41 89 c1 41 c1 e1 04 c4 81 49 fd 3c 0b c4 c1 7a 7f 3a 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 e9 c1 00 00 00 48 83 7c 24 60 00 0f 84 b5 00 00 00 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 c5 fa 7e 01 c5 fa 7e 0a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 2e 49 8b 00 4c 01 d8 c5 f9 6e 10 c4 e2 79 20 d2 c5 f9 fd c2 48 03 44 24 50 c5 f9 6e 10 c4 e2 79 20 d2 c5 f1 fd ca 49 83 c0 08 49 ff c9 75 d2 c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 4c 8b 44 24 70 41 89 00 49 83 c0 04 4c 89 44 24 70 44 8b 4c 24 20 66 45 89 0a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 48 ff 44 24 20 48 83 c1 08 48 83 c2 08 49 83 c3 04 48 83 6c 24 60 04 0f 85 58 ff ff ff 4c 89 d0 48 2b 44 24 40 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00' end
        if Y.x64_popcnt then satir_carp_kirp_indis4_avx2='48 8b 54 24 50 48 85 d2 0f 8c 35 04 00 00 48 f7 c2 03 00 00 00 0f 85 28 04 00 00 48 81 fa 00 04 00 00 0f 8f 1b 04 00 00 48 8b 44 24 20 48 85 c0 0f 8c 0d 04 00 00 48 3d 00 00 01 00 0f 8f 01 04 00 00 48 89 d1 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f ea 03 00 00 48 83 3c 24 00 0f 8c df 03 00 00 48 85 d2 0f 84 d2 03 00 00 48 83 fa 40 0f 84 28 01 00 00 48 8b 4c 24 60 48 89 54 24 60 48 8d 14 51 4c 8b 54 24 40 45 31 db 48 83 7c 24 60 20 0f 8c d8 02 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 12 c5 fe 6f 5a 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3a 49 8b 00 4c 01 d8 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 fd fd c4 c5 f5 fd cd 48 03 44 24 50 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 ed fd d4 c5 e5 fd dd 49 83 c0 08 49 ff c9 75 c6 c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 ed ee d4 c5 f5 ee cc c5 e5 ee dc c5 fd ea c5 c5 ed ea d5 c5 f5 ea cd c5 e5 ea dd c5 fd d5 c2 c5 f5 d5 cb c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 4c 8b 44 24 70 c4 c1 7e 7f 00 49 83 c0 20 4c 89 44 24 70 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c4 e2 79 79 6c 24 20 4c 8b 44 24 30 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 48 83 44 24 20 08 48 83 c1 40 48 83 c2 40 49 83 c3 20 48 83 6c 24 60 20 e9 ee fe ff ff 48 8b 4c 24 60 48 8b 54 24 70 4c 8b 54 24 40 4c 8b 5c 24 30 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 91 80 00 00 00 c5 fe 6f 99 a0 00 00 00 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 33 49 8b 00 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 fd fd c4 c5 f5 fd cd c4 e2 7d 20 60 40 c4 e2 7d 20 68 50 c5 ed fd d4 c5 e5 fd dd 49 83 c0 08 49 ff c9 75 cd c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 ed ee d4 c5 f5 ee cc c5 e5 ee dc c5 fd ea c5 c5 ed ea d5 c5 f5 ea cd c5 e5 ea dd c5 fd d5 c2 c5 f5 d5 cb c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c5 fe 7f 02 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c4 e2 79 79 6c 24 20 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 0b c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 c5 fe 6f 41 40 c5 fe 6f 49 60 c5 fe 6f 91 c0 00 00 00 c5 fe 6f 99 e0 00 00 00 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 34 49 8b 00 c4 e2 7d 20 60 20 c4 e2 7d 20 68 30 c5 fd fd c4 c5 f5 fd cd c4 e2 7d 20 60 60 c4 e2 7d 20 68 70 c5 ed fd d4 c5 e5 fd dd 49 83 c0 08 49 ff c9 75 cc c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 ed ee d4 c5 f5 ee cc c5 e5 ee dc c5 fd ea c5 c5 ed ea d5 c5 f5 ea cd c5 e5 ea dd c5 fd d5 c2 c5 f5 d5 cb c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c5 fe 7f 42 20 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 44 8b 44 24 20 41 83 c0 08 c4 c1 79 6e e8 c4 e2 79 79 ed 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 0b c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 e9 c1 00 00 00 48 83 7c 24 60 00 0f 84 b5 00 00 00 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 c5 fa 7e 01 c5 fa 7e 0a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 2e 49 8b 00 4c 01 d8 c5 f9 6e 10 c4 e2 79 20 d2 c5 f9 fd c2 48 03 44 24 50 c5 f9 6e 10 c4 e2 79 20 d2 c5 f1 fd ca 49 83 c0 08 49 ff c9 75 d2 c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 4c 8b 44 24 70 41 89 00 49 83 c0 04 4c 89 44 24 70 44 8b 4c 24 20 66 45 89 0a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 48 ff 44 24 20 48 83 c1 08 48 83 c2 08 49 83 c3 04 48 83 6c 24 60 04 0f 85 58 ff ff ff 4c 89 d0 48 2b 44 24 40 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00'; if not windows then satir_carp_kirp_indis4_avx2='48 8b 54 24 50 48 85 d2 0f 8c 0e 04 00 00 48 f7 c2 03 00 00 00 0f 85 01 04 00 00 48 81 fa 00 04 00 00 0f 8f f4 03 00 00 48 8b 44 24 20 48 85 c0 0f 8c e6 03 00 00 48 3d 00 00 01 00 0f 8f da 03 00 00 48 89 d1 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f c3 03 00 00 48 83 3c 24 00 0f 8c b8 03 00 00 48 85 d2 0f 84 ab 03 00 00 48 83 fa 40 0f 84 28 01 00 00 48 8b 4c 24 60 48 89 54 24 60 48 8d 14 51 4c 8b 54 24 40 45 31 db 48 83 7c 24 60 20 0f 8c b1 02 00 00 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 12 c5 fe 6f 5a 20 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3a 49 8b 00 4c 01 d8 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 fd fd c4 c5 f5 fd cd 48 03 44 24 50 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c5 ed fd d4 c5 e5 fd dd 49 83 c0 08 49 ff c9 75 c6 c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 ed ee d4 c5 f5 ee cc c5 e5 ee dc c5 fd ea c5 c5 ed ea d5 c5 f5 ea cd c5 e5 ea dd c5 fd d5 c2 c5 f5 d5 cb c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 4c 8b 44 24 70 c4 c1 7e 7f 00 49 83 c0 20 4c 89 44 24 70 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c4 e2 79 79 6c 24 20 4c 8b 44 24 30 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 48 83 44 24 20 08 48 83 c1 40 48 83 c2 40 49 83 c3 20 48 83 6c 24 60 20 e9 ee fe ff ff 48 8b 4c 24 60 48 8b 54 24 70 4c 8b 54 24 40 4c 8b 5c 24 30 c5 fe 6f 01 c5 fe 6f 49 20 c5 fe 6f 51 40 c5 fe 6f 59 60 c5 7e 6f 81 80 00 00 00 c5 7e 6f 89 a0 00 00 00 c5 7e 6f 91 c0 00 00 00 c5 7e 6f 99 e0 00 00 00 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 5b 49 8b 00 c4 e2 7d 20 20 c4 e2 7d 20 68 10 c4 e2 7d 20 70 20 c4 e2 7d 20 78 30 c5 fd fd c4 c5 f5 fd cd c5 ed fd d6 c5 e5 fd df c4 e2 7d 20 60 40 c4 e2 7d 20 68 50 c4 e2 7d 20 70 60 c4 e2 7d 20 78 70 c5 3d fd c4 c5 35 fd cd c5 2d fd d6 c5 25 fd df 49 83 c0 08 49 ff c9 75 a5 c5 dd ef e4 c5 d5 76 ed c5 d5 71 d5 08 c5 fd ee c4 c5 3d ee c4 c5 f5 ee cc c5 35 ee cc c5 fd ea c5 c5 3d ea c5 c5 f5 ea cd c5 35 ea cd c5 bd d5 c0 c5 b5 d5 c9 c5 fd 71 d0 08 c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c5 fe 7f 02 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c4 e2 79 79 74 24 20 41 89 c1 41 c1 e1 04 c4 81 49 fd 3c 0b c4 c1 7a 7f 3a f3 0f b8 c0 4d 8d 14 42 c5 ed ee d4 c5 2d ee d4 c5 e5 ee dc c5 25 ee dc c5 ed ea d5 c5 2d ea d5 c5 e5 ea dd c5 25 ea dd c5 ad d5 d2 c5 a5 d5 db c5 ed 71 d2 08 c5 e5 71 d3 08 c5 ed 67 d3 c4 e3 fd 00 d2 d8 c5 fe 7f 52 20 c5 ed 76 d4 c5 fc 50 c2 35 ff 00 00 00 44 8b 44 24 20 41 83 c0 08 c4 c1 79 6e f0 c4 e2 79 79 f6 41 89 c1 41 c1 e1 04 c4 81 49 fd 3c 0b c4 c1 7a 7f 3a f3 0f b8 c0 4d 8d 14 42 e9 c1 00 00 00 48 83 7c 24 60 00 0f 84 b5 00 00 00 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 c5 fa 7e 01 c5 fa 7e 0a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 2e 49 8b 00 4c 01 d8 c5 f9 6e 10 c4 e2 79 20 d2 c5 f9 fd c2 48 03 44 24 50 c5 f9 6e 10 c4 e2 79 20 d2 c5 f1 fd ca 49 83 c0 08 49 ff c9 75 d2 c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 4c 8b 44 24 70 41 89 00 49 83 c0 04 4c 89 44 24 70 44 8b 4c 24 20 66 45 89 0a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 48 ff 44 24 20 48 83 c1 08 48 83 c2 08 49 83 c3 04 48 83 6c 24 60 04 0f 85 58 ff ff ff 4c 89 d0 48 2b 44 24 40 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00' end end
        Y.simd_call_x64('satir_carp_kirp_indis4_avx2',satir_carp_kirp_indis4_avx2,e,128);if wide_done then mark(wide_done) end;return
      end
      if not arm and instruction=='avx' then
        local satir_carp_kirp_indis4_avx='48 8b 54 24 50 48 85 d2 0f 8c 48 03 00 00 48 f7 c2 03 00 00 00 0f 85 3b 03 00 00 48 81 fa 00 04 00 00 0f 8f 2e 03 00 00 48 8b 44 24 20 48 85 c0 0f 8c 20 03 00 00 48 3d 00 00 01 00 0f 8f 14 03 00 00 48 89 d1 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f fd 02 00 00 48 83 3c 24 00 0f 8c f2 02 00 00 48 85 d2 0f 84 e5 02 00 00 48 8b 4c 24 60 48 89 54 24 60 48 8d 14 51 4c 8b 54 24 40 45 31 db 48 83 7c 24 60 20 0f 8c f5 01 00 00 c5 fa 6f 01 c5 fa 6f 49 10 c5 fa 6f 12 c5 fa 6f 5a 10 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3a 49 8b 00 4c 01 d8 c4 e2 79 20 20 c4 e2 79 20 68 08 c5 f9 fd c4 c5 f1 fd cd 48 03 44 24 50 c4 e2 79 20 20 c4 e2 79 20 68 08 c5 e9 fd d4 c5 e1 fd dd 49 83 c0 08 49 ff c9 75 c6 c5 d9 ef e4 c5 d1 76 ed c5 d1 71 d5 08 c5 f9 ee c4 c5 e9 ee d4 c5 f1 ee cc c5 e1 ee dc c5 f9 ea c5 c5 e9 ea d5 c5 f1 ea cd c5 e1 ea dd c5 f9 d5 c2 c5 f1 d5 cb c5 f9 71 d0 08 c5 f1 71 d1 08 c5 f9 67 c1 4c 8b 44 24 70 c4 c1 7a 7f 00 c5 f9 76 c4 c5 f8 50 c0 89 44 24 68 49 83 c3 10 c5 fa 6f 41 20 c5 fa 6f 49 30 c5 fa 6f 52 20 c5 fa 6f 5a 30 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 3a 49 8b 00 4c 01 d8 c4 e2 79 20 20 c4 e2 79 20 68 08 c5 f9 fd c4 c5 f1 fd cd 48 03 44 24 50 c4 e2 79 20 20 c4 e2 79 20 68 08 c5 e9 fd d4 c5 e1 fd dd 49 83 c0 08 49 ff c9 75 c6 c5 d9 ef e4 c5 d1 76 ed c5 d1 71 d5 08 c5 f9 ee c4 c5 e9 ee d4 c5 f1 ee cc c5 e1 ee dc c5 f9 ea c5 c5 e9 ea d5 c5 f1 ea cd c5 e1 ea dd c5 f9 d5 c2 c5 f1 d5 cb c5 f9 71 d0 08 c5 f1 71 d1 08 c5 f9 67 c1 4c 8b 44 24 70 c4 c1 7a 7f 40 10 49 83 c0 20 4c 89 44 24 70 c5 f9 76 c4 c5 f8 50 c0 c1 e0 04 0b 44 24 68 35 ff 00 00 00 44 8b 4c 24 20 c4 c1 79 6e e9 c5 fb 70 ed 00 c5 f9 70 ed 00 4c 8b 44 24 30 41 89 c1 41 c1 e1 04 c4 81 51 fd 14 08 c4 c1 7a 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 48 83 44 24 20 08 48 83 c1 40 48 83 c2 40 49 83 c3 10 48 83 6c 24 60 20 e9 ff fd ff ff 48 83 7c 24 60 00 0f 84 b5 00 00 00 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 c5 fa 7e 01 c5 fa 7e 0a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 2e 49 8b 00 4c 01 d8 c5 f9 6e 10 c4 e2 79 20 d2 c5 f9 fd c2 48 03 44 24 50 c5 f9 6e 10 c4 e2 79 20 d2 c5 f1 fd ca 49 83 c0 08 49 ff c9 75 d2 c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 4c 8b 44 24 70 41 89 00 49 83 c0 04 4c 89 44 24 70 44 8b 4c 24 20 66 45 89 0a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 48 ff 44 24 20 48 83 c1 08 48 83 c2 08 49 83 c3 04 48 83 6c 24 60 04 0f 85 58 ff ff ff 4c 89 d0 48 2b 44 24 40 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00'
        Y.simd_call_x64('satir_carp_kirp_indis4_avx',satir_carp_kirp_indis4_avx,e,128);return
      end
      if not arm and instruction=='sse2' then
        local satir_carp_kirp_indis4_sse2='48 8b 54 24 50 48 85 d2 0f 8c 8e 03 00 00 48 f7 c2 03 00 00 00 0f 85 81 03 00 00 48 81 fa 00 04 00 00 0f 8f 74 03 00 00 48 8b 44 24 20 48 85 c0 0f 8c 66 03 00 00 48 3d 00 00 01 00 0f 8f 5a 03 00 00 48 89 d1 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 43 03 00 00 48 83 3c 24 00 0f 8c 38 03 00 00 48 85 d2 0f 84 2b 03 00 00 48 8b 4c 24 60 48 89 54 24 60 48 8d 14 51 4c 8b 54 24 40 45 31 db 48 83 7c 24 60 20 0f 8c 33 02 00 00 f3 0f 6f 01 f3 0f 6f 49 10 f3 0f 6f 12 f3 0f 6f 5a 10 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 58 49 8b 00 4c 01 d8 f3 0f 6f 20 66 0f 6f ec 66 0f 60 e4 66 0f 68 ed 66 0f 71 e4 08 66 0f 71 e5 08 66 0f fd c4 66 0f fd cd 48 03 44 24 50 f3 0f 6f 20 66 0f 6f ec 66 0f 60 e4 66 0f 68 ed 66 0f 71 e4 08 66 0f 71 e5 08 66 0f fd d4 66 0f fd dd 49 83 c0 08 49 ff c9 75 a8 66 0f ef e4 66 0f 76 ed 66 0f 71 d5 08 66 0f ee c4 66 0f ee d4 66 0f ee cc 66 0f ee dc 66 0f ea c5 66 0f ea d5 66 0f ea cd 66 0f ea dd 66 0f d5 c2 66 0f d5 cb 66 0f 71 d0 08 66 0f 71 d1 08 66 0f 67 c1 4c 8b 44 24 70 f3 41 0f 7f 00 66 0f 76 c4 0f 50 c0 89 44 24 68 49 83 c3 10 f3 0f 6f 41 20 f3 0f 6f 49 30 f3 0f 6f 52 20 f3 0f 6f 5a 30 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 58 49 8b 00 4c 01 d8 f3 0f 6f 20 66 0f 6f ec 66 0f 60 e4 66 0f 68 ed 66 0f 71 e4 08 66 0f 71 e5 08 66 0f fd c4 66 0f fd cd 48 03 44 24 50 f3 0f 6f 20 66 0f 6f ec 66 0f 60 e4 66 0f 68 ed 66 0f 71 e4 08 66 0f 71 e5 08 66 0f fd d4 66 0f fd dd 49 83 c0 08 49 ff c9 75 a8 66 0f ef e4 66 0f 76 ed 66 0f 71 d5 08 66 0f ee c4 66 0f ee d4 66 0f ee cc 66 0f ee dc 66 0f ea c5 66 0f ea d5 66 0f ea cd 66 0f ea dd 66 0f d5 c2 66 0f d5 cb 66 0f 71 d0 08 66 0f 71 d1 08 66 0f 67 c1 4c 8b 44 24 70 f3 41 0f 7f 40 10 49 83 c0 20 4c 89 44 24 70 66 0f 76 c4 0f 50 c0 c1 e0 04 0b 44 24 68 35 ff 00 00 00 44 8b 4c 24 20 66 41 0f 6e e9 f2 0f 70 ed 00 66 0f 70 ed 00 4c 8b 44 24 30 41 89 c1 41 c1 e1 04 f3 43 0f 6f 14 08 66 0f fd d5 f3 41 0f 7f 12 41 89 c1 41 d1 e9 41 83 e1 55 44 29 c8 41 89 c1 41 c1 e9 02 41 83 e1 33 83 e0 33 44 01 c8 41 89 c1 41 c1 e9 04 44 01 c8 83 e0 0f 4d 8d 14 42 48 83 44 24 20 08 48 83 c1 40 48 83 c2 40 49 83 c3 10 48 83 6c 24 60 20 e9 c1 fd ff ff 48 83 7c 24 60 00 0f 84 bd 00 00 00 66 0f ef e4 66 0f 76 db 66 0f 71 d3 08 f3 0f 7e 01 f3 0f 7e 0a 4c 8b 44 24 10 4c 8b 0c 24 4d 85 c9 74 36 49 8b 00 4c 01 d8 66 0f 6e 10 66 0f 60 d2 66 0f 71 e2 08 66 0f fd c2 48 03 44 24 50 66 0f 6e 10 66 0f 60 d2 66 0f 71 e2 08 66 0f fd ca 49 83 c0 08 49 ff c9 75 ca 66 0f ee c4 66 0f ee cc 66 0f ea c3 66 0f ea cb 66 0f d5 c1 66 0f 71 d0 08 66 0f 67 c4 66 0f 7e c0 4c 8b 44 24 70 41 89 00 49 83 c0 04 4c 89 44 24 70 44 8b 4c 24 20 66 45 89 0a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 48 ff 44 24 20 48 83 c1 08 48 83 c2 08 49 83 c3 04 48 83 6c 24 60 04 0f 85 50 ff ff ff 4c 89 d0 48 2b 44 24 40 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 81 c4 80 00 00 00'
        Y.simd_call_x64('satir_carp_kirp_indis4_sse2',satir_carp_kirp_indis4_sse2,e,128);return
      end
      generate({'call','__t_satır_çarp_kırp_indis4_düz',e[3],type='i64'});return
    end
    if special=='çarp_kırp_indis4_i16_u8' then
      local wide_done
      if not arm and (instruction=='avx512bw' or (instruction=='auto' and Y.avx512_auto)) then

        local carp_indis4_avx512bw='4c 8b 4c 24 30 48 8b 04 24 4d 85 c9 0f 8c 3d 02 00 00 49 f7 c1 03 00 00 00 0f 85 30 02 00 00 49 81 f9 00 00 04 00 0f 8f 23 02 00 00 48 85 c0 0f 8c 1a 02 00 00 48 3d 00 00 01 00 0f 8f 0e 02 00 00 4c 89 c9 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f f7 01 00 00 4d 85 c9 0f 84 ea 01 00 00 4c 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 4c 8b 54 24 20 4c 8b 5c 24 10 c5 f9 6e e8 c4 e2 79 79 ed c5 fa 6f 25 d4 01 00 00 62 a1 5d 40 ef e4 b8 ff 00 00 00 62 e2 7d 48 7b e8 62 e1 fe 48 6f 35 c9 01 00 00 49 83 e9 40 0f 8c 25 01 00 00 62 e1 5d 40 ee 01 62 e1 5d 40 ee 12 62 e1 5d 40 ee 49 01 62 e1 5d 40 ee 5a 01 62 a1 7d 40 ea c5 62 a1 6d 40 ea d5 62 a1 75 40 ea cd 62 a1 65 40 ea dd 62 a1 7d 40 d5 c2 62 a1 75 40 d5 cb 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 cd 40 36 c0 62 d1 fe 48 7f 00 62 f2 7d 48 27 c8 c5 f8 93 c1 25 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 c1 e8 04 41 89 c3 41 d1 eb 41 83 e3 55 44 29 d8 41 89 c3 41 c1 eb 02 41 83 e3 33 83 e0 33 44 01 d8 41 89 c3 41 c1 eb 04 44 01 d8 83 e0 0f 4c 8b 5c 24 10 4d 8d 14 42 c5 d1 fd ec c4 e3 f9 30 c9 08 c5 f8 93 c1 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 c1 e8 04 41 89 c3 41 d1 eb 41 83 e3 55 44 29 d8 41 89 c3 41 c1 eb 02 41 83 e3 33 83 e0 33 44 01 d8 41 89 c3 41 c1 eb 04 44 01 d8 83 e0 0f 4c 8b 5c 24 10 4d 8d 14 42 c5 d1 fd ec 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 83 c0 40 49 83 e9 40 0f 8d db fe ff ff 49 83 c1 40 74 63 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 c4 c1 79 7e eb c5 fa 7e 01 c5 fa 7e 0a c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 41 89 00 66 45 89 1a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 41 ff c3 48 83 c1 08 48 83 c2 08 49 83 c0 04 49 83 e9 04 75 af 4c 89 d0 48 2b 44 24 20 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70 eb 50 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00 00 00 00 00 00 00 00 00 02 00 00 00 00 00 00 00 04 00 00 00 00 00 00 00 06 00 00 00 00 00 00 00 01 00 00 00 00 00 00 00 03 00 00 00 00 00 00 00 05 00 00 00 00 00 00 00 07 00 00 00 00 00 00 00'
        if Y.x64_popcnt then carp_indis4_avx512bw='4c 8b 4c 24 30 48 8b 04 24 4d 85 c9 0f 8c df 01 00 00 49 f7 c1 03 00 00 00 0f 85 d2 01 00 00 49 81 f9 00 00 04 00 0f 8f c5 01 00 00 48 85 c0 0f 8c bc 01 00 00 48 3d 00 00 01 00 0f 8f b0 01 00 00 4c 89 c9 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 99 01 00 00 4d 85 c9 0f 84 8c 01 00 00 4c 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 4c 8b 54 24 20 4c 8b 5c 24 10 c5 f9 6e e8 c4 e2 79 79 ed c5 fa 6f 25 76 01 00 00 62 a1 5d 40 ef e4 b8 ff 00 00 00 62 e2 7d 48 7b e8 62 e1 fe 48 6f 35 6b 01 00 00 49 83 e9 40 0f 8c c7 00 00 00 62 e1 5d 40 ee 01 62 e1 5d 40 ee 12 62 e1 5d 40 ee 49 01 62 e1 5d 40 ee 5a 01 62 a1 7d 40 ea c5 62 a1 6d 40 ea d5 62 a1 75 40 ea cd 62 a1 65 40 ea dd 62 a1 7d 40 d5 c2 62 a1 75 40 d5 cb 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 cd 40 36 c0 62 d1 fe 48 7f 00 62 f2 7d 48 27 c8 c5 f8 93 c1 25 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 c5 d1 fd ec c4 e3 f9 30 c9 08 c5 f8 93 c1 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 c5 d1 fd ec 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 83 c0 40 49 83 e9 40 0f 8d 39 ff ff ff 49 83 c1 40 74 63 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 c4 c1 79 7e eb c5 fa 7e 01 c5 fa 7e 0a c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 41 89 00 66 45 89 1a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 41 ff c3 48 83 c1 08 48 83 c2 08 49 83 c0 04 49 83 e9 04 75 af 4c 89 d0 48 2b 44 24 20 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70 eb 50 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00 00 00 00 00 00 00 00 00 02 00 00 00 00 00 00 00 04 00 00 00 00 00 00 00 06 00 00 00 00 00 00 00 01 00 00 00 00 00 00 00 03 00 00 00 00 00 00 00 05 00 00 00 00 00 00 00 07 00 00 00 00 00 00 00' end
        local carp_indis4_vbmi2='4c 8b 4c 24 30 48 8b 04 24 4d 85 c9 0f 8c b6 01 00 00 49 f7 c1 03 00 00 00 0f 85 a9 01 00 00 49 81 f9 00 00 04 00 0f 8f 9c 01 00 00 48 85 c0 0f 8c 93 01 00 00 48 3d 00 00 01 00 0f 8f 87 01 00 00 4c 89 c9 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 70 01 00 00 4d 85 c9 0f 84 63 01 00 00 4c 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 4c 8b 54 24 20 62 e2 7d 28 7b f8 62 e1 45 20 fd 3d 53 01 00 00 b8 10 00 00 00 62 62 7d 28 7b c0 62 a1 5d 40 ef e4 b8 ff 00 00 00 62 e2 7d 48 7b e8 62 e1 fe 48 6f 35 4d 01 00 00 49 83 e9 40 0f 8c 98 00 00 00 62 e1 5d 40 ee 01 62 e1 5d 40 ee 12 62 e1 5d 40 ee 49 01 62 e1 5d 40 ee 5a 01 62 a1 7d 40 ea c5 62 a1 6d 40 ea d5 62 a1 75 40 ea cd 62 a1 65 40 ea dd 62 a1 7d 40 d5 c2 62 a1 75 40 d5 cb 62 b1 7d 40 71 d0 08 62 b1 75 40 71 d1 08 62 b1 7d 40 67 c1 62 f2 cd 40 36 c0 62 d1 fe 48 7f 00 62 f2 7d 48 27 c8 62 c2 fd 29 63 3a c5 f8 93 c1 f3 0f b8 c0 4d 8d 14 42 62 81 45 20 fd f8 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 83 c0 40 49 83 e9 40 0f 8d 68 ff ff ff 49 83 c1 40 74 64 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 62 c1 7d 08 7e fb c5 fa 7e 01 c5 fa 7e 0a c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 41 89 00 66 45 89 1a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 41 ff c3 48 83 c1 08 48 83 c2 08 49 83 c0 04 49 83 e9 04 75 af 4c 89 d0 48 2b 44 24 20 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70 eb 60 00 00 01 00 02 00 03 00 04 00 05 00 06 00 07 00 08 00 09 00 0a 00 0b 00 0c 00 0d 00 0e 00 0f 00 00 00 00 00 00 00 00 00 02 00 00 00 00 00 00 00 04 00 00 00 00 00 00 00 06 00 00 00 00 00 00 00 01 00 00 00 00 00 00 00 03 00 00 00 00 00 00 00 05 00 00 00 00 00 00 00 07 00 00 00 00 00 00 00'
        if Y.x64_popcnt then
          local no_vbmi2=label(); wide_done=label()
          H.x64_cpu_dal(8192,no_vbmi2)
          Y.simd_call_x64('carp_indis4_vbmi2',carp_indis4_vbmi2,e,112);jump(wide_done);mark(no_vbmi2)
        end
        if instruction=='avx512bw' then Y.simd_call_x64('carp_indis4_avx512bw',carp_indis4_avx512bw,e,112);if wide_done then mark(wide_done) end;return end
        local fallback=label(); if not wide_done then wide_done=label() end
        H.x64_cpu_dal(16,fallback)
        Y.simd_call_x64('carp_indis4_avx512bw',carp_indis4_avx512bw,e,112);jump(wide_done);mark(fallback)
      end
      if not arm and instruction=='auto' then
        local fallback,fallback2,done=label(),label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        H.x64_cpu_dal(2,fallback2)
        instruction='avx';generate(e);instruction='auto';jump(done);mark(fallback2)
        instruction='sse2';generate(e);instruction='auto';mark(done)
        if wide_done then mark(wide_done) end;return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512') then
        local carp_indis4_avx2='4c 8b 4c 24 30 48 8b 04 24 4d 85 c9 0f 8c a8 01 00 00 49 f7 c1 03 00 00 00 0f 85 9b 01 00 00 49 81 f9 00 00 04 00 0f 8f 8e 01 00 00 48 85 c0 0f 8c 85 01 00 00 48 3d 00 00 01 00 0f 8f 79 01 00 00 4c 89 c9 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 62 01 00 00 4d 85 c9 0f 84 55 01 00 00 4c 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 4c 8b 54 24 20 4c 8b 5c 24 10 c5 f9 6e e8 c4 e2 79 79 ed c5 dd ef e4 c5 e5 76 db c5 e5 71 d3 08 49 83 e9 20 0f 8c b3 00 00 00 c5 dd ee 01 c5 dd ee 0a c5 fd ea c3 c5 f5 ea cb c5 fd d5 c1 c5 fd 71 d0 08 c5 dd ee 49 20 c5 dd ee 52 20 c5 f5 ea cb c5 ed ea d3 c5 f5 d5 ca c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c4 c1 7e 7f 00 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 c1 e8 04 41 89 c3 41 d1 eb 41 83 e3 55 44 29 d8 41 89 c3 41 c1 eb 02 41 83 e3 33 83 e0 33 44 01 d8 41 89 c3 41 c1 eb 04 44 01 d8 83 e0 0f 4c 8b 5c 24 10 4d 8d 14 42 c5 d1 fd 2d 93 00 00 00 48 83 c1 40 48 83 c2 40 49 83 c0 20 49 83 e9 20 0f 8d 4d ff ff ff 49 83 c1 20 74 56 c4 c1 79 7e eb c5 fa 7e 01 c5 fa 7e 0a c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 41 89 00 66 45 89 1a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 41 ff c3 48 83 c1 08 48 83 c2 08 49 83 c0 04 49 83 e9 04 75 af 4c 89 d0 48 2b 44 24 20 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70 eb 10 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00'
        if not windows then carp_indis4_avx2='4c 8b 4c 24 30 48 8b 04 24 4d 85 c9 0f 8c 07 03 00 00 49 f7 c1 03 00 00 00 0f 85 fa 02 00 00 49 81 f9 00 00 04 00 0f 8f ed 02 00 00 48 85 c0 0f 8c e4 02 00 00 48 3d 00 00 01 00 0f 8f d8 02 00 00 4c 89 c9 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f c1 02 00 00 4d 85 c9 0f 84 b4 02 00 00 4c 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 4c 8b 54 24 20 4c 8b 5c 24 10 c5 f9 6e e8 c4 e2 79 79 ed c5 dd ef e4 c5 e5 76 db c5 e5 71 d3 08 c5 fa 6f 35 91 02 00 00 49 83 e9 40 0f 8c 54 01 00 00 c5 dd ee 01 c5 dd ee 0a c5 fd ea c3 c5 f5 ea cb c5 fd d5 c1 c5 fd 71 d0 08 c5 dd ee 49 20 c5 dd ee 52 20 c5 f5 ea cb c5 ed ea d3 c5 f5 d5 ca c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c4 c1 7e 7f 00 c5 fd 76 c4 c5 fc 50 c0 c5 dd ee 79 40 c5 5d ee 42 40 c5 c5 ea fb c5 3d ea c3 c5 bd d5 ff c5 c5 71 d7 08 c5 5d ee 41 60 c5 5d ee 4a 60 c5 3d ea c3 c5 35 ea cb c4 41 3d d5 c1 c4 c1 3d 71 d0 08 c4 c1 45 67 f8 c4 e3 fd 00 ff d8 c4 c1 7e 7f 78 20 c5 c5 76 fc 35 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 c1 e8 04 41 89 c3 41 d1 eb 41 83 e3 55 44 29 d8 41 89 c3 41 c1 eb 02 41 83 e3 33 83 e0 33 44 01 d8 41 89 c3 41 c1 eb 04 44 01 d8 83 e0 0f 4c 8b 5c 24 10 4d 8d 14 42 c5 d1 fd ee c5 fc 50 c7 35 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 c1 e8 04 41 89 c3 41 d1 eb 41 83 e3 55 44 29 d8 41 89 c3 41 c1 eb 02 41 83 e3 33 83 e0 33 44 01 d8 41 89 c3 41 c1 eb 04 44 01 d8 83 e0 0f 4c 8b 5c 24 10 4d 8d 14 42 c5 d1 fd ee 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 83 c0 40 49 83 e9 40 0f 8d ac fe ff ff 49 83 c1 40 49 83 f9 20 0f 8c a9 00 00 00 c5 dd ee 01 c5 dd ee 0a c5 fd ea c3 c5 f5 ea cb c5 fd d5 c1 c5 fd 71 d0 08 c5 dd ee 49 20 c5 dd ee 52 20 c5 f5 ea cb c5 ed ea d3 c5 f5 d5 ca c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c4 c1 7e 7f 00 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 c1 e8 04 41 89 c3 41 d1 eb 41 83 e3 55 44 29 d8 41 89 c3 41 c1 eb 02 41 83 e3 33 83 e0 33 44 01 d8 41 89 c3 41 c1 eb 04 44 01 d8 83 e0 0f 4c 8b 5c 24 10 4d 8d 14 42 c5 d1 fd ee 48 83 c1 40 48 83 c2 40 49 83 c0 20 49 83 e9 20 4d 85 c9 74 56 c4 c1 79 7e eb c5 fa 7e 01 c5 fa 7e 0a c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 41 89 00 66 45 89 1a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 41 ff c3 48 83 c1 08 48 83 c2 08 49 83 c0 04 49 83 e9 04 75 af 4c 89 d0 48 2b 44 24 20 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70 eb 10 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00' end
        if Y.x64_popcnt then carp_indis4_avx2='4c 8b 4c 24 30 48 8b 04 24 4d 85 c9 0f 8c 75 01 00 00 49 f7 c1 03 00 00 00 0f 85 68 01 00 00 49 81 f9 00 00 04 00 0f 8f 5b 01 00 00 48 85 c0 0f 8c 52 01 00 00 48 3d 00 00 01 00 0f 8f 46 01 00 00 4c 89 c9 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 2f 01 00 00 4d 85 c9 0f 84 22 01 00 00 4c 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 4c 8b 54 24 20 4c 8b 5c 24 10 c5 f9 6e e8 c4 e2 79 79 ed c5 dd ef e4 c5 e5 76 db c5 e5 71 d3 08 49 83 e9 20 0f 8c 80 00 00 00 c5 dd ee 01 c5 dd ee 0a c5 fd ea c3 c5 f5 ea cb c5 fd d5 c1 c5 fd 71 d0 08 c5 dd ee 49 20 c5 dd ee 52 20 c5 f5 ea cb c5 ed ea d3 c5 f5 d5 ca c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c4 c1 7e 7f 00 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 c5 d1 fd 2d 8f 00 00 00 48 83 c1 40 48 83 c2 40 49 83 c0 20 49 83 e9 20 7d 80 49 83 c1 20 74 56 c4 c1 79 7e eb c5 fa 7e 01 c5 fa 7e 0a c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 41 89 00 66 45 89 1a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 41 ff c3 48 83 c1 08 48 83 c2 08 49 83 c0 04 49 83 e9 04 75 af 4c 89 d0 48 2b 44 24 20 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70 eb 10 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00'; if not windows then carp_indis4_avx2='4c 8b 4c 24 30 48 8b 04 24 4d 85 c9 0f 8c 76 02 00 00 49 f7 c1 03 00 00 00 0f 85 69 02 00 00 49 81 f9 00 00 04 00 0f 8f 5c 02 00 00 48 85 c0 0f 8c 53 02 00 00 48 3d 00 00 01 00 0f 8f 47 02 00 00 4c 89 c9 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f 30 02 00 00 4d 85 c9 0f 84 23 02 00 00 4c 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 4c 8b 54 24 20 4c 8b 5c 24 10 c5 f9 6e e8 c4 e2 79 79 ed c5 dd ef e4 c5 e5 76 db c5 e5 71 d3 08 c5 fa 6f 35 00 02 00 00 49 83 e9 40 0f 8c f6 00 00 00 c5 dd ee 01 c5 dd ee 0a c5 fd ea c3 c5 f5 ea cb c5 fd d5 c1 c5 fd 71 d0 08 c5 dd ee 49 20 c5 dd ee 52 20 c5 f5 ea cb c5 ed ea d3 c5 f5 d5 ca c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c4 c1 7e 7f 00 c5 fd 76 c4 c5 fc 50 c0 c5 dd ee 79 40 c5 5d ee 42 40 c5 c5 ea fb c5 3d ea c3 c5 bd d5 ff c5 c5 71 d7 08 c5 5d ee 41 60 c5 5d ee 4a 60 c5 3d ea c3 c5 35 ea cb c4 41 3d d5 c1 c4 c1 3d 71 d0 08 c4 c1 45 67 f8 c4 e3 fd 00 ff d8 c4 c1 7e 7f 78 20 c5 c5 76 fc 35 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 c5 d1 fd ee c5 fc 50 c7 35 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 c5 d1 fd ee 48 81 c1 80 00 00 00 48 81 c2 80 00 00 00 49 83 c0 40 49 83 e9 40 0f 8d 0a ff ff ff 49 83 c1 40 49 83 f9 20 7c 7a c5 dd ee 01 c5 dd ee 0a c5 fd ea c3 c5 f5 ea cb c5 fd d5 c1 c5 fd 71 d0 08 c5 dd ee 49 20 c5 dd ee 52 20 c5 f5 ea cb c5 ed ea d3 c5 f5 d5 ca c5 f5 71 d1 08 c5 fd 67 c1 c4 e3 fd 00 c0 d8 c4 c1 7e 7f 00 c5 fd 76 c4 c5 fc 50 c0 35 ff 00 00 00 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 f3 0f b8 c0 4d 8d 14 42 c5 d1 fd ee 48 83 c1 40 48 83 c2 40 49 83 c0 20 49 83 e9 20 4d 85 c9 74 56 c4 c1 79 7e eb c5 fa 7e 01 c5 fa 7e 0a c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 41 89 00 66 45 89 1a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 41 ff c3 48 83 c1 08 48 83 c2 08 49 83 c0 04 49 83 e9 04 75 af 4c 89 d0 48 2b 44 24 20 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70 eb 10 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00' end end
        Y.simd_call_x64('carp_indis4_avx2',carp_indis4_avx2,e,112);if wide_done then mark(wide_done) end;return
      end
      if not arm and instruction=='avx' then
        local carp_indis4_avx='4c 8b 4c 24 30 48 8b 04 24 4d 85 c9 0f 8c f1 01 00 00 49 f7 c1 03 00 00 00 0f 85 e4 01 00 00 49 81 f9 00 00 04 00 0f 8f d7 01 00 00 48 85 c0 0f 8c ce 01 00 00 48 3d 00 00 01 00 0f 8f c2 01 00 00 4c 89 c9 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f ab 01 00 00 4d 85 c9 0f 84 9e 01 00 00 4c 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 4c 8b 54 24 20 c5 f9 6e e8 c5 fb 70 ed 00 c5 f9 70 ed 00 c5 d9 ef e4 c5 e1 76 db c5 e1 71 d3 08 49 83 e9 20 0f 8c fc 00 00 00 c5 d9 ee 01 c5 d9 ee 0a c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 d9 ee 49 10 c5 d9 ee 52 10 c5 f1 ea cb c5 e9 ea d3 c5 f1 d5 ca c5 f1 71 d1 08 c5 f9 67 c1 c4 c1 7a 7f 00 c5 f9 76 c4 c5 f8 50 c0 c5 d9 ee 41 20 c5 d9 ee 4a 20 c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 d9 ee 49 30 c5 d9 ee 52 30 c5 f1 ea cb c5 e9 ea d3 c5 f1 d5 ca c5 f1 71 d1 08 c5 f9 67 c1 c4 c1 7a 7f 40 10 c5 f9 76 c4 c5 78 50 d8 41 c1 e3 04 44 09 d8 35 ff 00 00 00 4c 8b 5c 24 10 c1 e0 04 c4 c1 51 fd 14 03 c4 c1 7a 7f 12 c1 e8 04 41 89 c3 41 d1 eb 41 83 e3 55 44 29 d8 41 89 c3 41 c1 eb 02 41 83 e3 33 83 e0 33 44 01 d8 41 89 c3 41 c1 eb 04 44 01 d8 83 e0 0f 4d 8d 14 42 c5 d1 fd 2d 93 00 00 00 48 83 c1 40 48 83 c2 40 49 83 c0 20 49 83 e9 20 0f 8d 04 ff ff ff 49 83 c1 20 74 56 c4 c1 79 7e eb c5 fa 7e 01 c5 fa 7e 0a c5 f9 ee c4 c5 f1 ee cc c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c4 c5 f9 7e c0 41 89 00 66 45 89 1a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 41 ff c3 48 83 c1 08 48 83 c2 08 49 83 c0 04 49 83 e9 04 75 af 4c 89 d0 48 2b 44 24 20 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 70 eb 10 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00'
        Y.simd_call_x64('carp_indis4_avx',carp_indis4_avx,e,112);return
      end
      if not arm and instruction=='sse2' then
        local carp_indis4_sse2='4c 8b 4c 24 30 48 8b 04 24 4d 85 c9 0f 8c 18 02 00 00 49 f7 c1 03 00 00 00 0f 85 0b 02 00 00 49 81 f9 00 00 04 00 0f 8f fe 01 00 00 48 85 c0 0f 8c f5 01 00 00 48 3d 00 00 01 00 0f 8f e9 01 00 00 4c 89 c9 48 c1 e9 02 48 01 c1 48 81 f9 00 00 01 00 0f 8f d2 01 00 00 4d 85 c9 0f 84 c5 01 00 00 4c 8b 44 24 60 48 8b 4c 24 50 48 8b 54 24 40 4c 8b 54 24 20 66 0f 6e e8 f2 0f 70 ed 00 66 0f 70 ed 00 66 0f ef e4 66 0f 76 db 66 0f 71 d3 08 49 83 e9 20 0f 8c 23 01 00 00 f3 0f 6f 01 f3 0f 6f 0a 66 0f ee c4 66 0f ee cc 66 0f ea c3 66 0f ea cb 66 0f d5 c1 66 0f 71 d0 08 f3 0f 6f 49 10 f3 0f 6f 52 10 66 0f ee cc 66 0f ee d4 66 0f ea cb 66 0f ea d3 66 0f d5 ca 66 0f 71 d1 08 66 0f 67 c1 f3 41 0f 7f 00 66 0f 76 c4 0f 50 c0 f3 0f 6f 41 20 f3 0f 6f 4a 20 66 0f ee c4 66 0f ee cc 66 0f ea c3 66 0f ea cb 66 0f d5 c1 66 0f 71 d0 08 f3 0f 6f 49 30 f3 0f 6f 52 30 66 0f ee cc 66 0f ee d4 66 0f ea cb 66 0f ea d3 66 0f d5 ca 66 0f 71 d1 08 66 0f 67 c1 f3 41 0f 7f 40 10 66 0f 76 c4 44 0f 50 d8 41 c1 e3 04 44 09 d8 35 ff 00 00 00 4c 8b 5c 24 10 c1 e0 04 f3 41 0f 6f 14 03 66 0f fd d5 f3 41 0f 7f 12 c1 e8 04 41 89 c3 41 d1 eb 41 83 e3 55 44 29 d8 41 89 c3 41 c1 eb 02 41 83 e3 33 83 e0 33 44 01 d8 41 89 c3 41 c1 eb 04 44 01 d8 83 e0 0f 4d 8d 14 42 f3 0f 6f 15 94 00 00 00 66 0f fd ea 48 83 c1 40 48 83 c2 40 49 83 c0 20 49 83 e9 20 0f 8d dd fe ff ff 49 83 c1 20 74 56 66 41 0f 7e eb f3 0f 7e 01 f3 0f 7e 0a 66 0f ee c4 66 0f ee cc 66 0f ea c3 66 0f ea cb 66 0f d5 c1 66 0f 71 d0 08 66 0f 67 c4 66 0f 7e c0 41 89 00 66 45 89 1a 85 c0 0f 95 c0 0f b6 c0 4d 8d 14 42 41 ff c3 48 83 c1 08 48 83 c2 08 49 83 c0 04 49 83 e9 04 75 af 4c 89 d0 48 2b 44 24 20 48 d1 e8 eb 0b 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 83 c4 70 eb 10 08 00 08 00 08 00 08 00 08 00 08 00 08 00 08 00'
        Y.simd_call_x64('carp_indis4_sse2',carp_indis4_sse2,e,112);return
      end
      if arm and instruction=='neon' then
        if not e.yb_hazir then
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        local carp_indis4_neon='7f 00 00 f1 8b 11 00 54 7f 04 40 f2 41 11 00 54 7f 00 41 f1 0c 11 00 54 df 00 00 f1 cb 10 00 54 df 40 40 f1 8c 10 00 54 c7 08 43 8b ff 40 40 f1 2c 10 00 54 07 00 80 d2 a3 0f 00 b4 10 10 00 9c d1 0c 02 4e 12 85 00 4f 63 00 01 f1 6b 08 00 54 20 04 c1 ac 42 0c c1 ac 24 14 c1 ac 46 1c c1 ac 00 28 21 2e 21 28 21 2e 42 28 21 2e 63 28 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e 84 28 21 2e a5 28 21 2e c6 28 21 2e e7 28 21 2e 84 c0 26 2e a5 c0 27 2e 84 58 05 4e 00 10 81 ac 00 8c a0 4e 84 8c a4 4e 13 18 44 4e 73 1e 30 4e 73 ba 71 4e 68 3e 02 0e 20 04 c1 ac 42 0c c1 ac 24 14 c1 ac 46 1c c1 ac 00 28 21 2e 21 28 21 2e 42 28 21 2e 63 28 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e 84 28 21 2e a5 28 21 2e c6 28 21 2e e7 28 21 2e 84 c0 26 2e a5 c0 27 2e 84 58 05 4e 00 10 81 ac 00 8c a0 4e 84 8c a4 4e 14 18 44 4e 94 1e 30 4e 94 ba 71 4e 89 3e 02 0e 0a 1d 00 12 a3 78 ea 3c 2a 1d 00 12 a2 78 ea 3c 63 84 71 4e 31 86 72 4e 8a 04 07 8b 43 01 80 3d e7 20 48 8b 42 84 71 4e 31 86 72 4e 8a 04 07 8b 42 01 80 3d e7 20 49 8b 63 00 01 f1 ea f7 ff 54 63 80 00 b1 4b 04 00 54 20 04 c1 ac 42 0c c1 ac 24 14 c1 ac 46 1c c1 ac 00 28 21 2e 21 28 21 2e 42 28 21 2e 63 28 21 2e 00 c0 22 2e 21 c0 23 2e 00 58 01 4e 84 28 21 2e a5 28 21 2e c6 28 21 2e e7 28 21 2e 84 c0 26 2e a5 c0 27 2e 84 58 05 4e 00 10 81 ac 00 8c a0 4e 84 8c a4 4e 02 18 44 4e 42 1c 30 4e 42 b8 71 4e 48 3c 02 0e 09 1d 00 12 a3 78 e9 3c 63 84 71 4e 8a 04 07 8b 43 01 80 3d e7 20 48 8b 31 86 72 4e 63 80 00 d1 63 80 00 b1 20 02 00 54 26 3e 02 0e 20 84 40 fc 41 84 40 fc 00 28 21 2e 21 28 21 2e 00 c0 21 2e 00 84 08 0f 00 44 00 bc 08 00 26 1e 8a 04 07 8b 46 01 00 79 1f 01 00 71 e7 04 87 9a c6 04 00 91 63 10 00 f1 41 fe ff 54 e0 03 07 aa 07 00 00 14 00 00 80 92 05 00 00 14 01 01 02 01 04 01 08 01 10 01 20 01 40 01 80 01'
        Y.simd_call_arm('carp_indis4_neon',carp_indis4_neon);return
      end
      generate({'call','__t_çarp_kırp_indis4_düz',e[3],type='i64'});return
    end

    if special=='seyrek_karma_indis_u8_i8_i32' then
      if not arm and instruction=='auto' then
        local fallback,done=label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        generate({'call','__t_seyrek_karma_indis_düz',e[3],type='i64'});mark(done);return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw') then
        local mixed_sparse_avx2='48 83 7c 24 20 20 0f 85 1e 04 00 00 48 83 7c 24 30 00 0f 8c 12 04 00 00 48 f7 44 24 30 03 00 00 00 0f 85 03 04 00 00 4c 8b 0c 24 4d 85 c9 0f 8c f6 03 00 00 48 8b 4c 24 30 48 c1 e9 02 49 39 c9 0f 8f e4 03 00 00 48 83 ec 30 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 48 8b 94 24 80 00 00 00 4c 8b 94 24 90 00 00 00 4c 8b 5c 24 40 49 83 f9 04 7c 53 41 8b 03 0f b7 c8 c1 e8 10 48 8b 0c ca 4c 8b 04 c2 48 83 e1 fe 49 83 e0 fe 0f 18 09 0f 18 49 40 41 0f 18 08 41 0f 18 48 40 41 8b 43 04 0f b7 c8 c1 e8 10 48 8b 0c ca 4c 8b 04 c2 48 83 e1 fe 49 83 e0 fe 0f 18 09 0f 18 49 40 41 0f 18 08 41 0f 18 48 40 4c 8b 44 24 70 c4 c1 7e 6f 00 c4 c1 7e 6f 48 20 c4 c1 7e 6f 50 40 c4 c1 7e 6f 58 60 c5 d5 75 ed c5 d5 71 d5 0f 49 83 e9 02 0f 8c da 00 00 00 41 8b 03 0f b7 c8 c1 e8 10 41 89 c0 c4 c2 7d 58 24 8a c4 82 7d 58 3c 82 48 8b 0c ca 4e 8b 04 c2 48 89 c8 4c 09 c0 a8 01 0f 85 a3 01 00 00 c4 e2 5d 04 31 c4 42 45 04 00 c5 cd f5 f5 c5 3d f5 c5 c5 bd fe f6 c5 fd fe c6 c4 e2 5d 04 71 20 c4 42 45 04 40 20 c5 cd f5 f5 c5 3d f5 c5 c5 bd fe f6 c5 f5 fe ce c4 e2 5d 04 71 40 c4 42 45 04 40 40 c5 cd f5 f5 c5 3d f5 c5 c5 bd fe f6 c5 ed fe d6 c4 e2 5d 04 71 60 c4 42 45 04 40 60 c5 cd f5 f5 c5 3d f5 c5 c5 bd fe f6 c5 e5 fe de 49 83 f9 04 7c 2a 41 8b 43 08 0f b7 c8 c1 e8 10 48 8b 0c ca 4c 8b 04 c2 48 83 e1 fe 49 83 e0 fe 0f 18 09 0f 18 49 40 41 0f 18 08 41 0f 18 48 40 49 83 c3 04 49 83 e9 02 0f 8d 26 ff ff ff 49 83 c1 02 0f 84 b6 00 00 00 41 0f b7 0b c4 c2 7d 58 24 8a 48 8b 0c ca f6 c1 01 75 39 c4 e2 5d 04 31 c5 cd f5 f5 c5 fd fe c6 c4 e2 5d 04 71 20 c5 cd f5 f5 c5 f5 fe ce c4 e2 5d 04 71 40 c5 cd f5 f5 c5 ed fe d6 c4 e2 5d 04 71 60 c5 cd f5 f5 c5 e5 fe de eb 6a 48 ff c9 c4 e2 79 30 e4 c5 f9 70 f4 55 c4 e2 7d 58 e4 c4 e2 7d 58 f6 c5 5d f5 01 c5 bd fe c0 c5 5d f5 41 20 c5 bd fe c9 c5 5d f5 41 40 c5 bd fe d2 c5 5d f5 41 60 c5 bd fe db c5 4d f5 81 80 00 00 00 c5 bd fe c0 c5 4d f5 81 a0 00 00 00 c5 bd fe c9 c5 4d f5 81 c0 00 00 00 c5 bd fe d2 c5 4d f5 81 e0 00 00 00 c5 bd fe db 48 8b 84 24 a0 00 00 00 c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 48 83 c4 30 31 c0 e9 68 01 00 00 f6 c1 01 75 39 c4 e2 5d 04 31 c5 cd f5 f5 c5 fd fe c6 c4 e2 5d 04 71 20 c5 cd f5 f5 c5 f5 fe ce c4 e2 5d 04 71 40 c5 cd f5 f5 c5 ed fe d6 c4 e2 5d 04 71 60 c5 cd f5 f5 c5 e5 fe de eb 6a 48 ff c9 c4 e2 79 30 e4 c5 f9 70 f4 55 c4 e2 7d 58 e4 c4 e2 7d 58 f6 c5 5d f5 01 c5 bd fe c0 c5 5d f5 41 20 c5 bd fe c9 c5 5d f5 41 40 c5 bd fe d2 c5 5d f5 41 60 c5 bd fe db c5 4d f5 81 80 00 00 00 c5 bd fe c0 c5 4d f5 81 a0 00 00 00 c5 bd fe c9 c5 4d f5 81 c0 00 00 00 c5 bd fe d2 c5 4d f5 81 e0 00 00 00 c5 bd fe db 41 f6 c0 01 75 3c c4 c2 45 04 30 c5 cd f5 f5 c5 fd fe c6 c4 c2 45 04 70 20 c5 cd f5 f5 c5 f5 fe ce c4 c2 45 04 70 40 c5 cd f5 f5 c5 ed fe d6 c4 c2 45 04 70 60 c5 cd f5 f5 c5 e5 fe de e9 e1 fd ff ff 49 ff c8 c4 e2 79 30 ff c5 f9 70 f7 55 c4 e2 7d 58 ff c4 e2 7d 58 f6 c4 41 45 f5 00 c5 bd fe c0 c4 41 45 f5 40 20 c5 bd fe c9 c4 41 45 f5 40 40 c5 bd fe d2 c4 41 45 f5 40 60 c5 bd fe db c4 41 4d f5 80 80 00 00 00 c5 bd fe c0 c4 41 4d f5 80 a0 00 00 00 c5 bd fe c9 c4 41 4d f5 80 c0 00 00 00 c5 bd fe d2 c4 41 4d f5 80 e0 00 00 00 c5 bd fe db e9 6a fd ff ff 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00'
        if not windows then mixed_sparse_avx2='48 83 7c 24 20 20 0f 85 13 04 00 00 48 83 7c 24 30 00 0f 8c 07 04 00 00 48 f7 44 24 30 03 00 00 00 0f 85 f8 03 00 00 4c 8b 0c 24 4d 85 c9 0f 8c eb 03 00 00 48 8b 4c 24 30 48 c1 e9 02 49 39 c9 0f 8f d9 03 00 00 48 8b 54 24 50 4c 8b 54 24 60 4c 8b 5c 24 10 49 83 f9 04 7c 53 41 8b 03 0f b7 c8 c1 e8 10 48 8b 0c ca 4c 8b 04 c2 48 83 e1 fe 49 83 e0 fe 0f 18 09 0f 18 49 40 41 0f 18 08 41 0f 18 48 40 41 8b 43 04 0f b7 c8 c1 e8 10 48 8b 0c ca 4c 8b 04 c2 48 83 e1 fe 49 83 e0 fe 0f 18 09 0f 18 49 40 41 0f 18 08 41 0f 18 48 40 4c 8b 44 24 40 c4 c1 7e 6f 00 c4 c1 7e 6f 48 20 c4 c1 7e 6f 50 40 c4 c1 7e 6f 58 60 c4 41 3d ef c0 c4 41 35 ef c9 c4 41 2d ef d2 c4 41 25 ef db c5 d5 75 ed c5 d5 71 d5 0f 49 83 e9 02 0f 8c de 00 00 00 41 8b 03 0f b7 c8 c1 e8 10 41 89 c0 c4 c2 7d 58 24 8a c4 82 7d 58 3c 82 48 8b 0c ca 4e 8b 04 c2 48 89 c8 4c 09 c0 a8 01 0f 85 9f 01 00 00 c4 e2 5d 04 31 c4 42 45 04 20 c4 62 5d 04 69 20 c4 42 45 04 70 20 c5 cd f5 f5 c5 1d f5 e5 c5 15 f5 ed c5 0d f5 f5 c5 fd fe c6 c4 41 3d fe c4 c5 95 fe c9 c4 41 35 fe ce c4 e2 5d 04 71 40 c4 42 45 04 60 40 c4 62 5d 04 69 60 c4 42 45 04 70 60 c5 cd f5 f5 c5 1d f5 e5 c5 15 f5 ed c5 0d f5 f5 c5 ed fe d6 c4 41 2d fe d4 c5 95 fe db c4 41 25 fe de 49 83 f9 04 7c 2a 41 8b 43 08 0f b7 c8 c1 e8 10 48 8b 0c ca 4c 8b 04 c2 48 83 e1 fe 49 83 e0 fe 0f 18 09 0f 18 49 40 41 0f 18 08 41 0f 18 48 40 49 83 c3 04 49 83 e9 02 0f 8d 22 ff ff ff 49 83 c1 02 0f 84 b6 00 00 00 41 0f b7 0b c4 c2 7d 58 24 8a 48 8b 0c ca f6 c1 01 75 39 c4 e2 5d 04 31 c5 cd f5 f5 c5 fd fe c6 c4 e2 5d 04 71 20 c5 cd f5 f5 c5 f5 fe ce c4 e2 5d 04 71 40 c5 cd f5 f5 c5 ed fe d6 c4 e2 5d 04 71 60 c5 cd f5 f5 c5 e5 fe de eb 6a 48 ff c9 c4 e2 79 30 e4 c5 f9 70 f4 55 c4 e2 7d 58 e4 c4 e2 7d 58 f6 c5 5d f5 21 c5 9d fe c0 c5 5d f5 61 20 c5 9d fe c9 c5 5d f5 61 40 c5 9d fe d2 c5 5d f5 61 60 c5 9d fe db c5 4d f5 a1 80 00 00 00 c5 9d fe c0 c5 4d f5 a1 a0 00 00 00 c5 9d fe c9 c5 4d f5 a1 c0 00 00 00 c5 9d fe d2 c5 4d f5 a1 e0 00 00 00 c5 9d fe db c5 bd fe c0 c5 b5 fe c9 c5 ad fe d2 c5 a5 fe db 48 8b 44 24 70 c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 31 c0 e9 68 01 00 00 f6 c1 01 75 39 c4 e2 5d 04 31 c5 cd f5 f5 c5 fd fe c6 c4 e2 5d 04 71 20 c5 cd f5 f5 c5 f5 fe ce c4 e2 5d 04 71 40 c5 cd f5 f5 c5 ed fe d6 c4 e2 5d 04 71 60 c5 cd f5 f5 c5 e5 fe de eb 6a 48 ff c9 c4 e2 79 30 e4 c5 f9 70 f4 55 c4 e2 7d 58 e4 c4 e2 7d 58 f6 c5 5d f5 21 c5 9d fe c0 c5 5d f5 61 20 c5 9d fe c9 c5 5d f5 61 40 c5 9d fe d2 c5 5d f5 61 60 c5 9d fe db c5 4d f5 a1 80 00 00 00 c5 9d fe c0 c5 4d f5 a1 a0 00 00 00 c5 9d fe c9 c5 4d f5 a1 c0 00 00 00 c5 9d fe d2 c5 4d f5 a1 e0 00 00 00 c5 9d fe db 41 f6 c0 01 75 3c c4 c2 45 04 30 c5 cd f5 f5 c5 fd fe c6 c4 c2 45 04 70 20 c5 cd f5 f5 c5 f5 fe ce c4 c2 45 04 70 40 c5 cd f5 f5 c5 ed fe d6 c4 c2 45 04 70 60 c5 cd f5 f5 c5 e5 fe de e9 e9 fd ff ff 49 ff c8 c4 e2 79 30 ff c5 f9 70 f7 55 c4 e2 7d 58 ff c4 e2 7d 58 f6 c4 41 45 f5 20 c5 9d fe c0 c4 41 45 f5 60 20 c5 9d fe c9 c4 41 45 f5 60 40 c5 9d fe d2 c4 41 45 f5 60 60 c5 9d fe db c4 41 4d f5 a0 80 00 00 00 c5 9d fe c0 c4 41 4d f5 a0 a0 00 00 00 c5 9d fe c9 c4 41 4d f5 a0 c0 00 00 00 c5 9d fe d2 c4 41 4d f5 a0 e0 00 00 00 c5 9d fe db e9 72 fd ff ff 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00' end
        Y.simd_call_x64('mixed_sparse_avx2',mixed_sparse_avx2,e,128);return
      end
      generate({'call','__t_seyrek_karma_indis_düz',e[3],type='i64'});return
    end
    if special=='seyrek_çift_indis_u8_i16_i32' then
      if not arm and instruction=='auto' then
        local fallback,done=label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        generate({'call','__t_seyrek_çift_indis_düz',e[3],type='i64'});mark(done);return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw') then
        Y.args_push(e)
        local prepacked_sparse32_avx2='48 83 7c 24 20 20 0f 85 24 01 00 00 48 83 7c 24 30 00 0f 8c 18 01 00 00 48 f7 44 24 30 03 00 00 00 0f 85 09 01 00 00 4c 8b 0c 24 4d 85 c9 0f 8c fc 00 00 00 48 8b 4c 24 30 48 c1 e9 02 49 39 c9 0f 8f ea 00 00 00 48 83 ec 10 c5 fa 7f 34 24 48 8b 84 24 80 00 00 00 4c 8b 44 24 50 48 8b 54 24 60 4c 8b 54 24 70 4c 8b 5c 24 20 c4 c1 7e 6f 00 c4 c1 7e 6f 48 20 c4 c1 7e 6f 50 40 c4 c1 7e 6f 58 60 4d 85 c9 0f 84 85 00 00 00 41 0f b7 0b c4 c1 79 6e 24 8a 48 c1 e1 08 48 01 d1 c4 e2 79 30 e4 c5 f9 70 ec 55 c4 e2 7d 58 e4 c4 e2 7d 58 ed c5 dd f5 31 c5 fd fe c6 c5 dd f5 71 20 c5 f5 fe ce c5 dd f5 71 40 c5 ed fe d6 c5 dd f5 71 60 c5 e5 fe de c5 d5 f5 b1 80 00 00 00 c5 fd fe c6 c5 d5 f5 b1 a0 00 00 00 c5 f5 fe ce c5 d5 f5 b1 c0 00 00 00 c5 ed fe d6 c5 d5 f5 b1 e0 00 00 00 c5 e5 fe de 49 83 c3 02 49 ff c9 0f 85 7b ff ff ff c5 fe 7f 00 c5 fe 7f 48 20 c5 fe 7f 50 40 c5 fe 7f 58 60 c5 fa 6f 34 24 48 83 c4 10 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00'
        hex(prepacked_sparse32_avx2);return
      end
      generate({'call','__t_seyrek_çift_indis_düz',e[3],type='i64'});return
    end

    if special=='yoğun_çift_u8_i16_i32' then
      if not arm and instruction=='auto' then
        local fallback,done=label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        generate({'call','__t_yoğun_çift_düz',e[3],type='i64'});mark(done);return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw') then
        Y.args_push(e)
        local prepacked_dense16_avx2='48 83 3c 24 10 0f 85 22 01 00 00 4c 8b 4c 24 10 4d 85 c9 0f 8c 14 01 00 00 49 f7 c1 03 00 00 00 0f 85 07 01 00 00 48 8b 44 24 50 48 8b 4c 24 40 48 8b 54 24 30 4c 8b 44 24 20 c4 c1 7e 6f 00 c4 c1 7e 6f 48 20 49 83 e9 08 0f 8c 90 00 00 00 c4 e2 79 30 11 c4 e2 7d 58 da c5 e5 f5 22 c5 e5 f5 6a 20 c5 fd fe c4 c5 f5 fe cd c5 f9 70 da 55 c4 e2 7d 58 db c5 e5 f5 62 40 c5 e5 f5 6a 60 c5 fd fe c4 c5 f5 fe cd c5 f9 70 da aa c4 e2 7d 58 db c5 e5 f5 a2 80 00 00 00 c5 e5 f5 aa a0 00 00 00 c5 fd fe c4 c5 f5 fe cd c5 f9 70 da ff c4 e2 7d 58 db c5 e5 f5 a2 c0 00 00 00 c5 e5 f5 aa e0 00 00 00 c5 fd fe c4 c5 f5 fe cd 48 83 c1 08 48 81 c2 00 01 00 00 49 83 e9 08 0f 8d 70 ff ff ff 49 83 c1 08 74 3b c5 f9 6e 11 c4 e2 79 30 d2 c5 f9 70 da 55 c4 e2 7d 58 d2 c4 e2 7d 58 db c5 ed f5 22 c5 ed f5 6a 20 c5 fd fe c4 c5 f5 fe cd c5 e5 f5 62 40 c5 e5 f5 6a 60 c5 fd fe c4 c5 f5 fe cd c5 fe 7f 00 c5 fe 7f 48 20 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60'
        hex(prepacked_dense16_avx2);return
      end
      generate({'call','__t_yoğun_çift_düz',e[3],type='i64'});return
    end
    if special=='seyrek_blok_indis_u8_i8_i32' then
      local wide_done
      if not arm and (instruction=='avx512' or instruction=='avx512bw' or (instruction=='auto' and Y.avx512_auto)) then
        local fallback=label();wide_done=label()
        H.x64_cpu_dal(128,fallback)
        local seyrek_indis_vnni='4c 8b 54 24 20 48 83 7c 24 30 00 0f 8c 66 02 00 00 48 f7 44 24 30 03 00 00 00 0f 85 57 02 00 00 4d 85 d2 0f 8e 4e 02 00 00 49 f7 c2 0f 00 00 00 0f 85 41 02 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 34 02 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f 22 02 00 00 49 83 fa 20 0f 85 2e 02 00 00 48 8b 54 24 60 4c 8b 54 24 50 48 8b 4c 24 10 49 83 f9 04 7c 59 4c 8b 01 45 0f b7 d8 49 c1 e8 10 41 0f b7 c0 49 c1 e8 10 49 c1 e3 07 48 c1 e0 07 4d 01 d3 4c 01 d0 41 0f 18 0b 41 0f 18 4b 40 0f 18 08 0f 18 48 40 45 0f b7 d8 49 c1 e8 10 49 c1 e3 07 49 c1 e0 07 4d 01 d3 4d 01 d0 41 0f 18 0b 41 0f 18 4b 40 41 0f 18 08 41 0f 18 48 40 4c 8b 44 24 40 62 c1 7e 48 6f 00 62 c1 7e 48 6f 48 01 62 a1 6d 40 ef d2 62 a1 65 40 ef db 62 a1 5d 40 ef e4 62 a1 55 40 ef ed 62 a1 4d 40 ef f6 62 a1 45 40 ef ff 49 83 e9 04 0f 8c f5 00 00 00 4c 8b 01 45 0f b7 d8 49 c1 e8 10 41 0f b7 c0 49 c1 e8 10 62 b2 7d 48 58 04 9a 62 f2 7d 48 58 0c 82 49 c1 e3 07 48 c1 e0 07 4d 01 d3 4c 01 d0 62 c2 7d 48 50 03 62 c2 7d 48 50 4b 01 45 0f b7 d8 49 c1 e8 10 62 e2 75 48 50 10 62 e2 75 48 50 58 01 62 b2 7d 48 58 14 9a 62 b2 7d 48 58 1c 82 49 c1 e3 07 49 c1 e0 07 4d 01 d3 4d 01 d0 62 c2 6d 48 50 23 62 c2 6d 48 50 6b 01 62 c2 65 48 50 30 62 c2 65 48 50 78 01 49 83 f9 04 7c 5a 4c 8b 41 08 45 0f b7 d8 49 c1 e8 10 41 0f b7 c0 49 c1 e8 10 49 c1 e3 07 48 c1 e0 07 4d 01 d3 4c 01 d0 41 0f 18 0b 41 0f 18 4b 40 0f 18 08 0f 18 48 40 45 0f b7 d8 49 c1 e8 10 49 c1 e3 07 49 c1 e0 07 4d 01 d3 4d 01 d0 41 0f 18 0b 41 0f 18 4b 40 41 0f 18 08 41 0f 18 48 40 48 83 c1 08 49 83 e9 04 0f 8d 0b ff ff ff 49 83 c1 04 74 28 44 0f b7 19 62 b2 7d 48 58 04 9a 49 c1 e3 07 4d 01 d3 62 c2 7d 48 50 03 62 c2 7d 48 50 4b 01 48 83 c1 02 49 ff c9 75 d8 62 a1 7d 40 fe c2 62 a1 75 40 fe cb 62 a1 4d 40 fe e4 62 a1 45 40 fe ed 62 a1 7d 40 fe c4 62 a1 75 40 fe cd 48 8b 44 24 70 62 e1 7e 48 7f 00 62 e1 7e 48 7f 48 01 31 c0 c5 f8 77 48 81 c4 80 00 00 00 e9 7d 01 00 00 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00 e9 67 01 00 00 56 57 48 8b 84 24 80 00 00 00 48 8b 54 24 70 48 8b 74 24 60 4a 8d 3c 95 00 00 00 00 49 f7 c2 1f 00 00 00 0f 85 dd 00 00 00 4c 8b 44 24 50 62 d1 7e 48 6f 00 62 d1 7e 48 6f 48 01 48 81 44 24 50 80 00 00 00 62 f1 65 48 ef db 62 f1 5d 48 ef e4 48 8b 4c 24 20 4c 8b 4c 24 10 49 f7 c1 01 00 00 00 74 25 44 0f b7 19 62 b2 7d 48 58 14 9a 4c 0f af df 62 b2 6d 48 50 04 1e 62 b2 6d 48 50 4c 1e 01 48 83 c1 02 49 ff c9 4d 85 c9 74 47 44 0f b7 19 44 0f b7 41 02 62 b2 7d 48 58 14 9a 62 b2 7d 48 58 2c 82 4c 0f af df 4c 0f af c7 62 b2 6d 48 50 04 1e 62 b2 6d 48 50 4c 1e 01 62 b2 55 48 50 1c 06 62 b2 55 48 50 64 06 01 48 83 c1 04 49 83 e9 02 75 b9 62 f1 7d 48 fe c3 62 f1 75 48 fe cc 62 f1 7e 48 7f 00 62 f1 7e 48 7f 48 01 48 81 c6 80 00 00 00 48 05 80 00 00 00 49 83 ea 20 0f 85 25 ff ff ff eb 53 4c 8b 44 24 50 62 d1 7e 48 6f 00 48 83 44 24 50 40 48 8b 4c 24 20 4c 8b 4c 24 10 4d 85 c9 74 1f 44 0f b7 19 62 b2 7d 48 58 14 9a 4c 0f af df 62 b2 6d 48 50 04 1e 48 83 c1 02 49 ff c9 75 e1 62 f1 7e 48 7f 00 48 83 c6 40 48 83 c0 40 49 83 ea 10 75 ad 31 c0 c5 f8 77 5f 5e 48 81 c4 80 00 00 00'
        Y.simd_call_x64('seyrek_indis_vnni',seyrek_indis_vnni,e,128);jump(wide_done);mark(fallback)
      end
      if not arm and (instruction=='avx512bw' or (instruction=='auto' and Y.avx512_auto)) then
        local seyrek_indis_avx512bw='4c 8b 54 24 20 48 83 7c 24 30 00 0f 8c 95 03 00 00 48 f7 44 24 30 03 00 00 00 0f 85 86 03 00 00 4d 85 d2 0f 8e 7d 03 00 00 49 f7 c2 0f 00 00 00 0f 85 70 03 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 63 03 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f 51 03 00 00 49 83 fa 20 0f 85 6f 02 00 00 62 a1 7d 40 ef c0 62 a1 75 40 ef c9 62 a1 6d 40 ef d2 62 a1 65 40 ef db 62 a1 5d 40 ef e4 62 a1 55 40 ef ed 62 a1 4d 40 ef f6 62 a1 45 40 ef ff 48 8b 54 24 60 4c 8b 54 24 50 48 8b 4c 24 10 49 83 e9 02 0f 8c 07 01 00 00 44 8b 01 45 0f b7 d8 41 c1 e8 10 c4 a2 7d 58 04 9a c4 a2 7d 58 0c 82 62 62 7d 48 30 c0 62 62 7d 48 30 c9 49 c1 e3 07 49 c1 e0 07 4d 01 d3 4d 01 d0 62 42 7d 48 20 13 62 42 7d 48 20 18 62 01 2d 40 f5 d0 62 01 25 40 f5 d9 62 81 7d 40 fe c2 62 81 5d 40 fe e3 62 42 7d 48 20 53 01 62 42 7d 48 20 58 01 62 01 2d 40 f5 d0 62 01 25 40 f5 d9 62 81 75 40 fe ca 62 81 55 40 fe eb 62 42 7d 48 20 53 02 62 42 7d 48 20 58 02 62 01 2d 40 f5 d0 62 01 25 40 f5 d9 62 81 6d 40 fe d2 62 81 4d 40 fe f3 62 42 7d 48 20 53 03 62 42 7d 48 20 58 03 62 01 2d 40 f5 d0 62 01 25 40 f5 d9 62 81 65 40 fe da 62 81 45 40 fe fb 49 83 f9 06 7c 2c 44 8b 41 0c 45 0f b7 d8 41 c1 e8 10 49 c1 e3 07 49 c1 e0 07 4d 01 d3 4d 01 d0 41 0f 18 0b 41 0f 18 4b 40 41 0f 18 08 41 0f 18 48 40 48 83 c1 04 49 83 e9 02 0f 8d f9 fe ff ff 49 83 c1 02 74 62 44 0f b7 19 c4 a2 7d 58 04 9a 62 62 7d 48 30 c0 49 c1 e3 07 4d 01 d3 62 42 7d 48 20 13 62 01 2d 40 f5 d0 62 81 7d 40 fe c2 62 42 7d 48 20 53 01 62 01 2d 40 f5 d0 62 81 75 40 fe ca 62 42 7d 48 20 53 02 62 01 2d 40 f5 d0 62 81 6d 40 fe d2 62 42 7d 48 20 53 03 62 01 2d 40 f5 d0 62 81 65 40 fe da 62 a1 7d 40 fe c4 62 a1 75 40 fe cd 62 a1 6d 40 fe d6 62 a1 65 40 fe df 48 8b 44 24 70 4c 8b 44 24 40 62 e3 fd 48 3b c0 00 62 e3 fd 48 3b c1 01 c4 e2 7d 02 c1 c4 e3 fd 00 c0 d8 c4 c1 7d fe 00 c5 fe 7f 00 62 e3 fd 48 3b c8 00 62 e3 fd 48 3b c9 01 c4 e2 7d 02 c1 c4 e3 fd 00 c0 d8 c4 c1 7d fe 40 20 c5 fe 7f 40 20 62 e3 fd 48 3b d0 00 62 e3 fd 48 3b d1 01 c4 e2 7d 02 c1 c4 e3 fd 00 c0 d8 c4 c1 7d fe 40 40 c5 fe 7f 40 40 62 e3 fd 48 3b d8 00 62 e3 fd 48 3b d9 01 c4 e2 7d 02 c1 c4 e3 fd 00 c0 d8 c4 c1 7d fe 40 60 c5 fe 7f 40 60 31 c0 e9 df 00 00 00 48 8b 44 24 70 4c 8b 44 24 40 48 8b 4c 24 10 4c 8b 0c 24 62 a1 7d 40 ef c0 62 a1 75 40 ef c9 4d 85 c9 74 52 48 8b 54 24 60 44 0f b7 19 c4 a2 7d 58 04 9a 62 62 7d 48 30 c0 4c 0f af 5c 24 20 49 c1 e3 02 4c 03 5c 24 50 62 42 7d 48 20 13 62 01 2d 40 f5 d0 62 81 7d 40 fe c2 62 42 7d 48 20 5b 01 62 01 25 40 f5 d8 62 81 75 40 fe cb 48 83 c1 02 49 ff c9 75 b3 62 e3 fd 48 3b c0 00 62 e3 fd 48 3b c1 01 c4 e2 7d 02 c1 c4 e3 fd 00 c0 d8 c4 c1 7d fe 00 c5 fe 7f 00 62 e3 fd 48 3b c8 00 62 e3 fd 48 3b c9 01 c4 e2 7d 02 c1 c4 e3 fd 00 c0 d8 c4 c1 7d fe 40 20 c5 fe 7f 40 20 48 83 44 24 50 40 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 36 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00'
        if instruction=='avx512bw' then Y.simd_call_x64('seyrek_indis_avx512bw',seyrek_indis_avx512bw,e,128);mark(wide_done);return end
        local bw_fallback=label()
        H.x64_cpu_dal(16,bw_fallback)
        Y.simd_call_x64('seyrek_indis_avx512bw',seyrek_indis_avx512bw,e,128);jump(wide_done);mark(bw_fallback)
      end
      if not arm and instruction=='auto' then
        local fallback,fallback2,done=label(),label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        H.x64_cpu_dal(2,fallback2)
        instruction='avx';generate(e);instruction='auto';jump(done);mark(fallback2)
        instruction='sse2';generate(e);instruction='auto';mark(done)
        if wide_done then mark(wide_done) end;return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw') then

        local seyrek_indis_avx2='48 83 7c 24 20 20 0f 85 6b 02 00 00 48 83 7c 24 30 00 0f 8c 49 02 00 00 48 f7 44 24 30 03 00 00 00 0f 85 3a 02 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 2d 02 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f 1b 02 00 00 48 83 ec 40 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 48 8b 84 24 b0 00 00 00 4c 8b 84 24 80 00 00 00 48 8b 4c 24 50 48 8b 94 24 a0 00 00 00 4c 8b 94 24 90 00 00 00 c5 fd ef c0 c5 f5 ef c9 c5 ed ef d2 c5 e5 ef db c5 dd ef e4 c5 d5 ef ed c5 cd ef f6 c5 c5 ef ff 4d 85 c9 0f 84 bd 00 00 00 44 0f b7 19 c4 22 79 58 04 9a c4 42 7d 30 c0 49 c1 e3 07 4d 01 d3 c4 42 7d 20 0b c4 41 35 f5 c8 c4 c1 7d fe c1 c4 42 7d 20 4b 10 c4 41 35 f5 c8 c4 c1 75 fe c9 c4 42 7d 20 4b 20 c4 41 35 f5 c8 c4 c1 6d fe d1 c4 42 7d 20 4b 30 c4 41 35 f5 c8 c4 c1 65 fe d9 c4 42 7d 20 4b 40 c4 41 35 f5 c8 c4 c1 5d fe e1 c4 42 7d 20 4b 50 c4 41 35 f5 c8 c4 c1 55 fe e9 c4 42 7d 20 4b 60 c4 41 35 f5 c8 c4 c1 4d fe f1 c4 42 7d 20 4b 70 c4 41 35 f5 c8 c4 c1 45 fe f9 49 83 f9 05 7c 15 44 0f b7 59 08 49 c1 e3 07 4d 01 d3 41 0f 18 0b 41 0f 18 4b 40 48 83 c1 02 49 ff c9 0f 85 43 ff ff ff c4 e2 7d 02 c0 c4 c3 7d 39 c0 01 c4 c1 79 6c c0 c4 c1 79 fe 00 c5 fa 7f 00 c4 e2 75 02 c9 c4 c3 7d 39 c8 01 c4 c1 71 6c c8 c4 c1 71 fe 48 10 c5 fa 7f 48 10 c4 e2 6d 02 d2 c4 c3 7d 39 d0 01 c4 c1 69 6c d0 c4 c1 69 fe 50 20 c5 fa 7f 50 20 c4 e2 65 02 db c4 c3 7d 39 d8 01 c4 c1 61 6c d8 c4 c1 61 fe 58 30 c5 fa 7f 58 30 c4 e2 5d 02 e4 c4 c3 7d 39 e0 01 c4 c1 59 6c e0 c4 c1 59 fe 60 40 c5 fa 7f 60 40 c4 e2 55 02 ed c4 c3 7d 39 e8 01 c4 c1 51 6c e8 c4 c1 51 fe 68 50 c5 fa 7f 68 50 c4 e2 4d 02 f6 c4 c3 7d 39 f0 01 c4 c1 49 6c f0 c4 c1 49 fe 70 60 c5 fa 7f 70 60 c4 e2 45 02 ff c4 c3 7d 39 f8 01 c4 c1 41 6c f8 c4 c1 41 fe 78 70 c5 fa 7f 78 70 c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 48 83 c4 40 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00 e9 70 01 00 00 48 8b 44 24 70 4c 8b 44 24 40 4c 8b 54 24 20 48 83 7c 24 30 00 0f 8c 47 01 00 00 48 f7 44 24 30 03 00 00 00 0f 85 38 01 00 00 4d 85 d2 0f 8e 2f 01 00 00 49 f7 c2 0f 00 00 00 0f 85 22 01 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 15 01 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f 03 01 00 00 48 8b 4c 24 10 4c 8b 0c 24 c5 fd ef c0 c5 f5 ef c9 c5 ed ef d2 c5 e5 ef db 4d 85 c9 74 63 44 0f b7 19 48 8b 54 24 60 c4 a2 79 58 24 9a c4 e2 7d 30 e4 4c 0f af 5c 24 20 49 c1 e3 02 4c 03 5c 24 50 c4 c2 7d 20 2b c5 d5 f5 ec c5 fd fe c5 c4 c2 7d 20 6b 10 c5 d5 f5 ec c5 f5 fe cd c4 c2 7d 20 6b 20 c5 d5 f5 ec c5 ed fe d5 c4 c2 7d 20 6b 30 c5 d5 f5 ec c5 e5 fe dd 48 83 c1 02 49 ff c9 75 9d c4 e2 7d 02 c0 c4 e3 7d 39 c4 01 c5 f9 6c c4 c4 c1 79 fe 00 c5 fa 7f 00 c4 e2 75 02 c9 c4 e3 7d 39 cc 01 c5 f1 6c cc c4 c1 71 fe 48 10 c5 fa 7f 48 10 c4 e2 6d 02 d2 c4 e3 7d 39 d4 01 c5 e9 6c d4 c4 c1 69 fe 50 20 c5 fa 7f 50 20 c4 e2 65 02 db c4 e3 7d 39 dc 01 c5 e1 6c dc c4 c1 61 fe 58 30 c5 fa 7f 58 30 48 83 44 24 50 40 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 01 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 ec 80'
        if not windows then seyrek_indis_avx2='48 83 7c 24 20 20 0f 85 29 02 00 00 48 83 7c 24 30 00 0f 8c 07 02 00 00 48 f7 44 24 30 03 00 00 00 0f 85 f8 01 00 00 4c 8b 0c 24 4d 85 c9 0f 8c eb 01 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f d9 01 00 00 48 8b 44 24 70 4c 8b 44 24 40 48 8b 4c 24 10 48 8b 54 24 60 4c 8b 54 24 50 c5 fd ef c0 c5 f5 ef c9 c5 ed ef d2 c5 e5 ef db c5 dd ef e4 c5 d5 ef ed c5 cd ef f6 c5 c5 ef ff 4d 85 c9 0f 84 bd 00 00 00 44 0f b7 19 c4 22 79 58 04 9a c4 42 7d 30 c0 49 c1 e3 07 4d 01 d3 c4 42 7d 20 0b c4 41 35 f5 c8 c4 c1 7d fe c1 c4 42 7d 20 4b 10 c4 41 35 f5 c8 c4 c1 75 fe c9 c4 42 7d 20 4b 20 c4 41 35 f5 c8 c4 c1 6d fe d1 c4 42 7d 20 4b 30 c4 41 35 f5 c8 c4 c1 65 fe d9 c4 42 7d 20 4b 40 c4 41 35 f5 c8 c4 c1 5d fe e1 c4 42 7d 20 4b 50 c4 41 35 f5 c8 c4 c1 55 fe e9 c4 42 7d 20 4b 60 c4 41 35 f5 c8 c4 c1 4d fe f1 c4 42 7d 20 4b 70 c4 41 35 f5 c8 c4 c1 45 fe f9 49 83 f9 05 7c 15 44 0f b7 59 08 49 c1 e3 07 4d 01 d3 41 0f 18 0b 41 0f 18 4b 40 48 83 c1 02 49 ff c9 0f 85 43 ff ff ff c4 e2 7d 02 c0 c4 c3 7d 39 c0 01 c4 c1 79 6c c0 c4 c1 79 fe 00 c5 fa 7f 00 c4 e2 75 02 c9 c4 c3 7d 39 c8 01 c4 c1 71 6c c8 c4 c1 71 fe 48 10 c5 fa 7f 48 10 c4 e2 6d 02 d2 c4 c3 7d 39 d0 01 c4 c1 69 6c d0 c4 c1 69 fe 50 20 c5 fa 7f 50 20 c4 e2 65 02 db c4 c3 7d 39 d8 01 c4 c1 61 6c d8 c4 c1 61 fe 58 30 c5 fa 7f 58 30 c4 e2 5d 02 e4 c4 c3 7d 39 e0 01 c4 c1 59 6c e0 c4 c1 59 fe 60 40 c5 fa 7f 60 40 c4 e2 55 02 ed c4 c3 7d 39 e8 01 c4 c1 51 6c e8 c4 c1 51 fe 68 50 c5 fa 7f 68 50 c4 e2 4d 02 f6 c4 c3 7d 39 f0 01 c4 c1 49 6c f0 c4 c1 49 fe 70 60 c5 fa 7f 70 60 c4 e2 45 02 ff c4 c3 7d 39 f8 01 c4 c1 41 6c f8 c4 c1 41 fe 78 70 c5 fa 7f 78 70 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00 e9 70 01 00 00 48 8b 44 24 70 4c 8b 44 24 40 4c 8b 54 24 20 48 83 7c 24 30 00 0f 8c 47 01 00 00 48 f7 44 24 30 03 00 00 00 0f 85 38 01 00 00 4d 85 d2 0f 8e 2f 01 00 00 49 f7 c2 0f 00 00 00 0f 85 22 01 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 15 01 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f 03 01 00 00 48 8b 4c 24 10 4c 8b 0c 24 c5 fd ef c0 c5 f5 ef c9 c5 ed ef d2 c5 e5 ef db 4d 85 c9 74 63 44 0f b7 19 48 8b 54 24 60 c4 a2 79 58 24 9a c4 e2 7d 30 e4 4c 0f af 5c 24 20 49 c1 e3 02 4c 03 5c 24 50 c4 c2 7d 20 2b c5 d5 f5 ec c5 fd fe c5 c4 c2 7d 20 6b 10 c5 d5 f5 ec c5 f5 fe cd c4 c2 7d 20 6b 20 c5 d5 f5 ec c5 ed fe d5 c4 c2 7d 20 6b 30 c5 d5 f5 ec c5 e5 fe dd 48 83 c1 02 49 ff c9 75 9d c4 e2 7d 02 c0 c4 e3 7d 39 c4 01 c5 f9 6c c4 c4 c1 79 fe 00 c5 fa 7f 00 c4 e2 75 02 c9 c4 e3 7d 39 cc 01 c5 f1 6c cc c4 c1 71 fe 48 10 c5 fa 7f 48 10 c4 e2 6d 02 d2 c4 e3 7d 39 d4 01 c5 e9 6c d4 c4 c1 69 fe 50 20 c5 fa 7f 50 20 c4 e2 65 02 db c4 e3 7d 39 dc 01 c5 e1 6c dc c4 c1 61 fe 58 30 c5 fa 7f 58 30 48 83 44 24 50 40 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 01 ff ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 ec 80' end
        Y.simd_call_x64('seyrek_indis_avx2',seyrek_indis_avx2,e,128);if wide_done then mark(wide_done) end;return
      end
      if not arm and instruction=='avx' then
        local seyrek_indis_avx='4c 8b 54 24 20 48 83 7c 24 30 00 0f 8c 69 03 00 00 48 f7 44 24 30 03 00 00 00 0f 85 5a 03 00 00 4d 85 d2 0f 8e 51 03 00 00 49 f7 c2 0f 00 00 00 0f 85 44 03 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 37 03 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f 25 03 00 00 48 83 ec 40 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 48 8b 84 24 b0 00 00 00 4c 8b 84 24 80 00 00 00 48 8b 94 24 a0 00 00 00 49 83 fa 20 0f 85 6f 01 00 00 4c 8b 94 24 90 00 00 00 c5 f9 ef c0 c5 f1 ef c9 c5 e9 ef d2 c5 e1 ef db c5 d9 ef e4 c5 d1 ef ed c5 c9 ef f6 c5 c1 ef ff 48 8b 4c 24 50 4c 8b 4c 24 40 4d 85 c9 0f 84 b5 00 00 00 44 0f b7 19 c4 21 79 6e 04 9a c4 42 79 30 c0 c4 41 39 6c c0 49 c1 e3 07 4d 01 d3 c4 42 79 20 0b c4 41 31 f5 c8 c5 b1 fe c0 c4 42 79 20 4b 08 c4 41 31 f5 c8 c5 b1 fe c9 c4 42 79 20 4b 10 c4 41 31 f5 c8 c5 b1 fe d2 c4 42 79 20 4b 18 c4 41 31 f5 c8 c5 b1 fe db c4 42 79 20 4b 20 c4 41 31 f5 c8 c5 b1 fe e4 c4 42 79 20 4b 28 c4 41 31 f5 c8 c5 b1 fe ed c4 42 79 20 4b 30 c4 41 31 f5 c8 c5 b1 fe f6 c4 42 79 20 4b 38 c4 41 31 f5 c8 c5 b1 fe ff 49 83 f9 05 7c 10 44 0f b7 59 08 49 c1 e3 07 4d 01 d3 41 0f 18 0b 48 83 c1 02 49 ff c9 0f 85 4b ff ff ff c5 78 c6 c1 88 c5 f8 c6 c1 dd c5 b9 fe c0 c4 c1 79 fe 00 c5 fa 7f 00 c5 68 c6 c3 88 c5 e8 c6 d3 dd c5 b9 fe d2 c4 c1 69 fe 50 10 c5 fa 7f 50 10 c5 58 c6 c5 88 c5 d8 c6 e5 dd c5 b9 fe e4 c4 c1 59 fe 60 20 c5 fa 7f 60 20 c5 48 c6 c7 88 c5 c8 c6 f7 dd c5 b9 fe f6 c4 c1 49 fe 70 30 c5 fa 7f 70 30 48 83 c0 40 49 83 c0 40 49 83 c2 40 48 83 6c 24 60 10 0f 85 9e fe ff ff e9 5a 01 00 00 c5 f9 ef c0 c5 f1 ef c9 c5 e9 ef d2 c5 e1 ef db c5 d9 ef e4 c5 d1 ef ed c5 c9 ef f6 c5 c1 ef ff 48 8b 4c 24 50 4c 8b 4c 24 40 4d 85 c9 0f 84 aa 00 00 00 44 0f b7 19 c4 21 79 6e 04 9a c4 42 79 30 c0 c4 41 39 6c c0 4c 0f af 5c 24 60 49 c1 e3 02 4c 03 9c 24 90 00 00 00 c4 42 79 20 0b c4 41 31 f5 c8 c5 b1 fe c0 c4 42 79 20 4b 08 c4 41 31 f5 c8 c5 b1 fe c9 c4 42 79 20 4b 10 c4 41 31 f5 c8 c5 b1 fe d2 c4 42 79 20 4b 18 c4 41 31 f5 c8 c5 b1 fe db c4 42 79 20 4b 20 c4 41 31 f5 c8 c5 b1 fe e4 c4 42 79 20 4b 28 c4 41 31 f5 c8 c5 b1 fe ed c4 42 79 20 4b 30 c4 41 31 f5 c8 c5 b1 fe f6 c4 42 79 20 4b 38 c4 41 31 f5 c8 c5 b1 fe ff 48 83 c1 02 49 ff c9 0f 85 56 ff ff ff c5 78 c6 c1 88 c5 f8 c6 c1 dd c5 b9 fe c0 c4 c1 79 fe 00 c5 fa 7f 00 c5 68 c6 c3 88 c5 e8 c6 d3 dd c5 b9 fe d2 c4 c1 69 fe 50 10 c5 fa 7f 50 10 c5 58 c6 c5 88 c5 d8 c6 e5 dd c5 b9 fe e4 c4 c1 59 fe 60 20 c5 fa 7f 60 20 c5 48 c6 c7 88 c5 c8 c6 f7 dd c5 b9 fe f6 c4 c1 49 fe 70 30 c5 fa 7f 70 30 48 83 84 24 90 00 00 00 40 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 a6 fe ff ff c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 48 83 c4 40 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00'
        if not windows then seyrek_indis_avx='4c 8b 54 24 20 48 83 7c 24 30 00 0f 8c 1f 03 00 00 48 f7 44 24 30 03 00 00 00 0f 85 10 03 00 00 4d 85 d2 0f 8e 07 03 00 00 49 f7 c2 0f 00 00 00 0f 85 fa 02 00 00 4c 8b 0c 24 4d 85 c9 0f 8c ed 02 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f db 02 00 00 48 8b 44 24 70 4c 8b 44 24 40 48 8b 54 24 60 49 83 fa 20 0f 85 6b 01 00 00 4c 8b 54 24 50 c5 f9 ef c0 c5 f1 ef c9 c5 e9 ef d2 c5 e1 ef db c5 d9 ef e4 c5 d1 ef ed c5 c9 ef f6 c5 c1 ef ff 48 8b 4c 24 10 4c 8b 0c 24 4d 85 c9 0f 84 b5 00 00 00 44 0f b7 19 c4 21 79 6e 04 9a c4 42 79 30 c0 c4 41 39 6c c0 49 c1 e3 07 4d 01 d3 c4 42 79 20 0b c4 41 31 f5 c8 c5 b1 fe c0 c4 42 79 20 4b 08 c4 41 31 f5 c8 c5 b1 fe c9 c4 42 79 20 4b 10 c4 41 31 f5 c8 c5 b1 fe d2 c4 42 79 20 4b 18 c4 41 31 f5 c8 c5 b1 fe db c4 42 79 20 4b 20 c4 41 31 f5 c8 c5 b1 fe e4 c4 42 79 20 4b 28 c4 41 31 f5 c8 c5 b1 fe ed c4 42 79 20 4b 30 c4 41 31 f5 c8 c5 b1 fe f6 c4 42 79 20 4b 38 c4 41 31 f5 c8 c5 b1 fe ff 49 83 f9 05 7c 10 44 0f b7 59 08 49 c1 e3 07 4d 01 d3 41 0f 18 0b 48 83 c1 02 49 ff c9 0f 85 4b ff ff ff c5 78 c6 c1 88 c5 f8 c6 c1 dd c5 b9 fe c0 c4 c1 79 fe 00 c5 fa 7f 00 c5 68 c6 c3 88 c5 e8 c6 d3 dd c5 b9 fe d2 c4 c1 69 fe 50 10 c5 fa 7f 50 10 c5 58 c6 c5 88 c5 d8 c6 e5 dd c5 b9 fe e4 c4 c1 59 fe 60 20 c5 fa 7f 60 20 c5 48 c6 c7 88 c5 c8 c6 f7 dd c5 b9 fe f6 c4 c1 49 fe 70 30 c5 fa 7f 70 30 48 83 c0 40 49 83 c0 40 49 83 c2 40 48 83 6c 24 20 10 0f 85 9f fe ff ff e9 53 01 00 00 c5 f9 ef c0 c5 f1 ef c9 c5 e9 ef d2 c5 e1 ef db c5 d9 ef e4 c5 d1 ef ed c5 c9 ef f6 c5 c1 ef ff 48 8b 4c 24 10 4c 8b 0c 24 4d 85 c9 0f 84 a7 00 00 00 44 0f b7 19 c4 21 79 6e 04 9a c4 42 79 30 c0 c4 41 39 6c c0 4c 0f af 5c 24 20 49 c1 e3 02 4c 03 5c 24 50 c4 42 79 20 0b c4 41 31 f5 c8 c5 b1 fe c0 c4 42 79 20 4b 08 c4 41 31 f5 c8 c5 b1 fe c9 c4 42 79 20 4b 10 c4 41 31 f5 c8 c5 b1 fe d2 c4 42 79 20 4b 18 c4 41 31 f5 c8 c5 b1 fe db c4 42 79 20 4b 20 c4 41 31 f5 c8 c5 b1 fe e4 c4 42 79 20 4b 28 c4 41 31 f5 c8 c5 b1 fe ed c4 42 79 20 4b 30 c4 41 31 f5 c8 c5 b1 fe f6 c4 42 79 20 4b 38 c4 41 31 f5 c8 c5 b1 fe ff 48 83 c1 02 49 ff c9 0f 85 59 ff ff ff c5 78 c6 c1 88 c5 f8 c6 c1 dd c5 b9 fe c0 c4 c1 79 fe 00 c5 fa 7f 00 c5 68 c6 c3 88 c5 e8 c6 d3 dd c5 b9 fe d2 c4 c1 69 fe 50 10 c5 fa 7f 50 10 c5 58 c6 c5 88 c5 d8 c6 e5 dd c5 b9 fe e4 c4 c1 59 fe 60 20 c5 fa 7f 60 20 c5 48 c6 c7 88 c5 c8 c6 f7 dd c5 b9 fe f6 c4 c1 49 fe 70 30 c5 fa 7f 70 30 48 83 44 24 50 40 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 ad fe ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 81 c4 80 00 00 00' end
        Y.simd_call_x64('seyrek_indis_avx',seyrek_indis_avx,e,128);return
      end
      if not arm and instruction=='sse2' then
        local seyrek_indis_sse2='4c 8b 54 24 20 48 83 7c 24 30 00 0f 8c 87 04 00 00 48 f7 44 24 30 03 00 00 00 0f 85 78 04 00 00 4d 85 d2 0f 8e 6f 04 00 00 49 f7 c2 0f 00 00 00 0f 85 62 04 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 55 04 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f 43 04 00 00 48 83 ec 40 f3 0f 7f 34 24 f3 0f 7f 7c 24 10 f3 44 0f 7f 44 24 20 f3 44 0f 7f 4c 24 30 48 8b 84 24 b0 00 00 00 4c 8b 84 24 80 00 00 00 48 8b 94 24 a0 00 00 00 49 83 fa 20 0f 85 fc 01 00 00 4c 8b 94 24 90 00 00 00 66 0f ef c0 66 0f ef c9 66 0f ef d2 66 0f ef db 66 0f ef e4 66 0f ef ed 66 0f ef f6 66 0f ef ff 48 8b 4c 24 50 4c 8b 4c 24 40 4d 85 c9 0f 84 1a 01 00 00 44 0f b7 19 66 46 0f 6e 04 9a 66 45 0f ef c9 66 45 0f 60 c1 66 45 0f 6c c0 49 c1 e3 07 4d 01 d3 f3 45 0f 7e 0b 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe c1 f3 45 0f 7e 4b 08 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe c9 f3 45 0f 7e 4b 10 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe d1 f3 45 0f 7e 4b 18 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe d9 f3 45 0f 7e 4b 20 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe e1 f3 45 0f 7e 4b 28 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe e9 f3 45 0f 7e 4b 30 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe f1 f3 45 0f 7e 4b 38 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe f9 49 83 f9 05 7c 10 44 0f b7 59 08 49 c1 e3 07 4d 01 d3 41 0f 18 0b 48 83 c1 02 49 ff c9 0f 85 e6 fe ff ff 66 44 0f 6f c0 44 0f c6 c1 88 0f c6 c1 dd 66 41 0f fe c0 f3 45 0f 6f 08 66 41 0f fe c1 f3 0f 7f 00 66 44 0f 6f c2 44 0f c6 c3 88 0f c6 d3 dd 66 41 0f fe d0 f3 45 0f 6f 48 10 66 41 0f fe d1 f3 0f 7f 50 10 66 44 0f 6f c4 44 0f c6 c5 88 0f c6 e5 dd 66 41 0f fe e0 f3 45 0f 6f 48 20 66 41 0f fe e1 f3 0f 7f 60 20 66 44 0f 6f c6 44 0f c6 c7 88 0f c6 f7 dd 66 41 0f fe f0 f3 45 0f 6f 48 30 66 41 0f fe f1 f3 0f 7f 70 30 48 83 c0 40 49 83 c0 40 49 83 c2 40 48 83 6c 24 60 10 0f 85 11 fe ff ff e9 e7 01 00 00 66 0f ef c0 66 0f ef c9 66 0f ef d2 66 0f ef db 66 0f ef e4 66 0f ef ed 66 0f ef f6 66 0f ef ff 48 8b 4c 24 50 4c 8b 4c 24 40 4d 85 c9 0f 84 0f 01 00 00 44 0f b7 19 66 46 0f 6e 04 9a 66 45 0f ef c9 66 45 0f 60 c1 66 45 0f 6c c0 4c 0f af 5c 24 60 49 c1 e3 02 4c 03 9c 24 90 00 00 00 f3 45 0f 7e 0b 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe c1 f3 45 0f 7e 4b 08 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe c9 f3 45 0f 7e 4b 10 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe d1 f3 45 0f 7e 4b 18 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe d9 f3 45 0f 7e 4b 20 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe e1 f3 45 0f 7e 4b 28 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe e9 f3 45 0f 7e 4b 30 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe f1 f3 45 0f 7e 4b 38 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe f9 48 83 c1 02 49 ff c9 0f 85 f1 fe ff ff 66 44 0f 6f c0 44 0f c6 c1 88 0f c6 c1 dd 66 41 0f fe c0 f3 45 0f 6f 08 66 41 0f fe c1 f3 0f 7f 00 66 44 0f 6f c2 44 0f c6 c3 88 0f c6 d3 dd 66 41 0f fe d0 f3 45 0f 6f 48 10 66 41 0f fe d1 f3 0f 7f 50 10 66 44 0f 6f c4 44 0f c6 c5 88 0f c6 e5 dd 66 41 0f fe e0 f3 45 0f 6f 48 20 66 41 0f fe e1 f3 0f 7f 60 20 66 44 0f 6f c6 44 0f c6 c7 88 0f c6 f7 dd 66 41 0f fe f0 f3 45 0f 6f 48 30 66 41 0f fe f1 f3 0f 7f 70 30 48 83 84 24 90 00 00 00 40 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 19 fe ff ff f3 0f 6f 34 24 f3 0f 6f 7c 24 10 f3 44 0f 6f 44 24 20 f3 44 0f 6f 4c 24 30 48 83 c4 40 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 81 c4 80 00 00 00'
        if not windows then seyrek_indis_sse2='4c 8b 54 24 20 48 83 7c 24 30 00 0f 8c 39 04 00 00 48 f7 44 24 30 03 00 00 00 0f 85 2a 04 00 00 4d 85 d2 0f 8e 21 04 00 00 49 f7 c2 0f 00 00 00 0f 85 14 04 00 00 4c 8b 0c 24 4d 85 c9 0f 8c 07 04 00 00 4c 8b 5c 24 30 49 c1 eb 02 4d 39 d9 0f 8f f5 03 00 00 48 8b 44 24 70 4c 8b 44 24 40 48 8b 54 24 60 49 83 fa 20 0f 85 f8 01 00 00 4c 8b 54 24 50 66 0f ef c0 66 0f ef c9 66 0f ef d2 66 0f ef db 66 0f ef e4 66 0f ef ed 66 0f ef f6 66 0f ef ff 48 8b 4c 24 10 4c 8b 0c 24 4d 85 c9 0f 84 1a 01 00 00 44 0f b7 19 66 46 0f 6e 04 9a 66 45 0f ef c9 66 45 0f 60 c1 66 45 0f 6c c0 49 c1 e3 07 4d 01 d3 f3 45 0f 7e 0b 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe c1 f3 45 0f 7e 4b 08 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe c9 f3 45 0f 7e 4b 10 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe d1 f3 45 0f 7e 4b 18 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe d9 f3 45 0f 7e 4b 20 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe e1 f3 45 0f 7e 4b 28 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe e9 f3 45 0f 7e 4b 30 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe f1 f3 45 0f 7e 4b 38 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe f9 49 83 f9 05 7c 10 44 0f b7 59 08 49 c1 e3 07 4d 01 d3 41 0f 18 0b 48 83 c1 02 49 ff c9 0f 85 e6 fe ff ff 66 44 0f 6f c0 44 0f c6 c1 88 0f c6 c1 dd 66 41 0f fe c0 f3 45 0f 6f 08 66 41 0f fe c1 f3 0f 7f 00 66 44 0f 6f c2 44 0f c6 c3 88 0f c6 d3 dd 66 41 0f fe d0 f3 45 0f 6f 48 10 66 41 0f fe d1 f3 0f 7f 50 10 66 44 0f 6f c4 44 0f c6 c5 88 0f c6 e5 dd 66 41 0f fe e0 f3 45 0f 6f 48 20 66 41 0f fe e1 f3 0f 7f 60 20 66 44 0f 6f c6 44 0f c6 c7 88 0f c6 f7 dd 66 41 0f fe f0 f3 45 0f 6f 48 30 66 41 0f fe f1 f3 0f 7f 70 30 48 83 c0 40 49 83 c0 40 49 83 c2 40 48 83 6c 24 20 10 0f 85 12 fe ff ff e9 e0 01 00 00 66 0f ef c0 66 0f ef c9 66 0f ef d2 66 0f ef db 66 0f ef e4 66 0f ef ed 66 0f ef f6 66 0f ef ff 48 8b 4c 24 10 4c 8b 0c 24 4d 85 c9 0f 84 0c 01 00 00 44 0f b7 19 66 46 0f 6e 04 9a 66 45 0f ef c9 66 45 0f 60 c1 66 45 0f 6c c0 4c 0f af 5c 24 20 49 c1 e3 02 4c 03 5c 24 50 f3 45 0f 7e 0b 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe c1 f3 45 0f 7e 4b 08 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe c9 f3 45 0f 7e 4b 10 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe d1 f3 45 0f 7e 4b 18 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe d9 f3 45 0f 7e 4b 20 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe e1 f3 45 0f 7e 4b 28 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe e9 f3 45 0f 7e 4b 30 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe f1 f3 45 0f 7e 4b 38 66 45 0f 60 c9 66 41 0f 71 e1 08 66 45 0f f5 c8 66 41 0f fe f9 48 83 c1 02 49 ff c9 0f 85 f4 fe ff ff 66 44 0f 6f c0 44 0f c6 c1 88 0f c6 c1 dd 66 41 0f fe c0 f3 45 0f 6f 08 66 41 0f fe c1 f3 0f 7f 00 66 44 0f 6f c2 44 0f c6 c3 88 0f c6 d3 dd 66 41 0f fe d0 f3 45 0f 6f 48 10 66 41 0f fe d1 f3 0f 7f 50 10 66 44 0f 6f c4 44 0f c6 c5 88 0f c6 e5 dd 66 41 0f fe e0 f3 45 0f 6f 48 20 66 41 0f fe e1 f3 0f 7f 60 20 66 44 0f 6f c6 44 0f c6 c7 88 0f c6 f7 dd 66 41 0f fe f0 f3 45 0f 6f 48 30 66 41 0f fe f1 f3 0f 7f 70 30 48 83 44 24 50 40 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 20 fe ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff 48 81 c4 80 00 00 00' end
        Y.simd_call_x64('seyrek_indis_sse2',seyrek_indis_sse2,e,128);return
      end
      if arm and instruction=='neon' then
        local fallback,done=label(),label()
        if e.yb_hazir then yb_cpu_dal(512,fallback) else
          generate({'!=',{'&',{'var','__t_cpu_cache',global=globals.__t_cpu_cache,type='u64'},{'num',512,type='u64'},type='u64',operand='u64'},{'num',0,type='u64'},type='i64',operand='u64'})
          jump(fallback,true)
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        local sparse_indis_i8mm='9f 00 00 f1 6b 13 00 54 9f 04 40 f2 21 13 00 54 bf 00 00 f1 ed 12 00 54 bf 0c 40 f2 a1 12 00 54 ff 00 00 f1 6b 12 00 54 8c fc 42 d3 ff 00 0c eb 0c 12 00 54 ed 03 06 aa ee 03 07 aa aa f4 7e d3 0b 00 80 d2 bf 10 40 f2 61 0a 00 54 70 28 df 4c 74 28 df 4c e6 03 0d aa 4f 08 0b 8b e8 03 0e aa 18 04 00 4f 19 04 00 4f 1a 04 00 4f 1b 04 00 4f 1c 04 00 4f 1d 04 00 4f 1e 04 00 4f 1f 04 00 4f 1f 09 00 f1 8b 04 00 54 cc 24 40 78 29 78 6c b8 87 3d 0a 9b 20 0d 04 4e e1 08 c1 ac 10 9c 81 4e 11 9c 82 4e e1 08 c1 ac 12 9c 81 4e 13 9c 82 4e e1 08 c1 ac 14 9c 81 4e 15 9c 82 4e e1 08 c1 ac 16 9c 81 4e 17 9c 82 4e cc 24 40 78 29 78 6c b8 87 3d 0a 9b 20 0d 04 4e e1 08 c1 ac 18 9c 81 4e 19 9c 82 4e e1 08 c1 ac 1a 9c 81 4e 1b 9c 82 4e e1 08 c1 ac 1c 9c 81 4e 1d 9c 82 4e e1 08 c1 ac 1e 9c 81 4e 1f 9c 82 4e 08 09 00 d1 1f 09 00 f1 ca fb ff 54 10 86 b8 4e 31 86 b9 4e 52 86 ba 4e 73 86 bb 4e 94 86 bc 4e b5 86 bd 4e d6 86 be 4e f7 86 bf 4e 48 02 00 b4 cc 24 40 78 29 78 6c b8 87 3d 0a 9b 20 0d 04 4e e1 20 40 4c ec 00 01 91 10 9c 81 4e 11 9c 82 4e 12 9c 83 4e 13 9c 84 4e 81 21 40 4c 14 9c 81 4e 15 9c 82 4e 16 9c 83 4e 17 9c 84 4e 08 05 00 f1 01 fe ff 54 10 28 9f 4c 14 28 9f 4c 6b 81 00 91 7f 01 05 eb 0b f6 ff 54 36 00 00 14 70 28 df 4c e6 03 0d aa 4f 08 0b 8b e8 03 0e aa 18 04 00 4f 19 04 00 4f 1a 04 00 4f 1b 04 00 4f 1f 09 00 f1 0b 03 00 54 cc 24 40 78 29 78 6c b8 87 3d 0a 9b 20 0d 04 4e e1 08 c1 ac 10 9c 81 4e 11 9c 82 4e e1 08 c1 ac 12 9c 81 4e 13 9c 82 4e cc 24 40 78 29 78 6c b8 87 3d 0a 9b 20 0d 04 4e e1 08 c1 ac 18 9c 81 4e 19 9c 82 4e e1 08 c1 ac 1a 9c 81 4e 1b 9c 82 4e 08 09 00 d1 1f 09 00 f1 4a fd ff 54 10 86 b8 4e 31 86 b9 4e 52 86 ba 4e 73 86 bb 4e 88 01 00 b4 cc 24 40 78 29 78 6c b8 87 3d 0a 9b 20 0d 04 4e e1 20 40 4c 10 9c 81 4e 11 9c 82 4e 12 9c 83 4e 13 9c 84 4e 08 05 00 f1 c1 fe ff 54 10 28 9f 4c 6b 41 00 91 7f 01 05 eb 8b f9 ff 54 00 00 80 d2 02 00 00 14 00 00 80 92'

        if Y.l1_32 then
          local genel_yol=label()
          u32(0xf10080bf); condition_branch(genel_yol,1,0)
          local sparse_indis_l1_32_i8mm='9f 00 00 f1 4b 10 00 54 9f 04 40 f2 01 10 00 54 ff 00 00 f1 cb 0f 00 54 8c fc 42 d3 ff 00 0c eb 6c 0f 00 54 70 28 df 4c 74 28 40 4c 18 04 00 4f 19 04 00 4f 1a 04 00 4f 1b 04 00 4f 1c 04 00 4f 1d 04 00 4f 1e 04 00 4f 1f 04 00 4f e7 10 00 f1 0b 0a 00 54 c9 84 40 f8 2a 3d 40 92 2b 7d 50 d3 2c bd 60 d3 2d fd 70 d3 20 78 6a bc 21 78 6b bc 26 78 6c bc 27 78 6d bc 4a 1c 0a 8b 4b 1c 0b 8b 4c 1c 0c 8b 4d 1c 0d 8b 42 0d 40 ad 64 15 40 ad 50 f0 00 4f 98 f0 01 4f 71 f0 00 4f b9 f0 01 4f 42 0d 41 ad 64 15 41 ad 52 f0 00 4f 9a f0 01 4f 73 f0 00 4f bb f0 01 4f 42 0d 42 ad 64 15 42 ad 54 f0 00 4f 9c f0 01 4f 75 f0 00 4f bd f0 01 4f 42 0d 43 ad 64 15 43 ad 56 f0 00 4f 9e f0 01 4f 77 f0 00 4f bf f0 01 4f ff 10 00 f1 4b 01 00 54 c9 84 40 f8 23 3d 40 92 24 7d 50 d3 25 bd 60 d3 28 fd 70 d3 20 78 63 bc 21 78 64 bc 4a 1c 03 8b 4b 1c 04 8b 82 0d 40 ad a4 15 40 ad 50 f0 06 4f 98 f0 07 4f 71 f0 06 4f b9 f0 07 4f 82 0d 41 ad a4 15 41 ad 52 f0 06 4f 9a f0 07 4f 73 f0 06 4f bb f0 07 4f 82 0d 42 ad a4 15 42 ad 54 f0 06 4f 9c f0 07 4f 75 f0 06 4f bd f0 07 4f 82 0d 43 ad a4 15 43 ad 56 f0 06 4f 9e f0 07 4f 77 f0 06 4f bf f0 07 4f e7 10 00 f1 cb 00 00 54 26 78 65 bc 27 78 68 bc 4c 1c 05 8b 4d 1c 08 8b bf ff ff 17 e7 10 00 b1 40 02 00 54 ca 24 40 78 20 78 6a bc 4a 1c 0a 8b 42 0d 40 ad 44 15 41 ad 50 f0 00 4f 71 f0 00 4f 92 f0 00 4f b3 f0 00 4f 42 0d 42 ad 44 15 43 ad 54 f0 00 4f 75 f0 00 4f 96 f0 00 4f b7 f0 00 4f e7 04 00 f1 01 fe ff 54 10 86 b8 4e 31 86 b9 4e 52 86 ba 4e 73 86 bb 4e 94 86 bc 4e b5 86 bd 4e d6 86 be 4e f7 86 bf 4e 10 28 9f 4c 14 28 00 4c 00 00 80 d2 02 00 00 14 00 00 80 92'
          if linux then sparse_indis_l1_32_i8mm='9f 00 00 f1 8b 16 00 54 9f 04 40 f2 41 16 00 54 ff 00 00 f1 0b 16 00 54 8c fc 42 d3 ff 00 0c eb ac 15 00 54 70 28 df 4c 74 28 40 4c 18 04 00 4f 19 04 00 4f 1a 04 00 4f 1b 04 00 4f 1c 04 00 4f 1d 04 00 4f 1e 04 00 4f 1f 04 00 4f e7 10 00 f1 4b 10 00 54 c9 84 40 f8 2a 3d 40 92 2b 7d 50 d3 2c bd 60 d3 2d fd 70 d3 20 78 6a bc 21 78 6b bc 26 78 6c bc 27 78 6d bc 4a 1c 0a 8b 4b 1c 0b 8b 4c 1c 0c 8b 4d 1c 0d 8b ff 40 00 f1 cb 03 00 54 40 01 80 f9 40 21 80 f9 60 01 80 f9 60 21 80 f9 80 01 80 f9 80 21 80 f9 a0 01 80 f9 a0 21 80 f9 e3 03 06 aa 64 00 80 d2 69 84 40 f8 2e 3d 40 92 2f 7d 50 d3 4e 1c 0e 8b 4f 1c 0f 8b c0 01 80 f9 c0 21 80 f9 e0 01 80 f9 e0 21 80 f9 2e bd 60 d3 2f fd 70 d3 4e 1c 0e 8b 4f 1c 0f 8b c0 01 80 f9 c0 21 80 f9 e0 01 80 f9 e0 21 80 f9 84 04 00 f1 c1 fd ff 54 ff 40 00 f1 4b 02 00 54 c3 0c 40 f9 6e 3c 40 92 6f 7c 50 d3 4e 1c 0e 8b 4f 1c 0f 8b c0 01 80 f9 c0 21 80 f9 e0 01 80 f9 e0 21 80 f9 6e bc 60 d3 6f fc 70 d3 4e 1c 0e 8b 4f 1c 0f 8b c0 01 80 f9 c0 21 80 f9 e0 01 80 f9 e0 21 80 f9 42 0d 40 ad 64 15 40 ad 50 f0 00 4f 98 f0 01 4f 71 f0 00 4f b9 f0 01 4f 42 0d 41 ad 64 15 41 ad 52 f0 00 4f 9a f0 01 4f 73 f0 00 4f bb f0 01 4f 42 0d 42 ad 64 15 42 ad 54 f0 00 4f 9c f0 01 4f 75 f0 00 4f bd f0 01 4f 42 0d 43 ad 64 15 43 ad 56 f0 00 4f 9e f0 01 4f 77 f0 00 4f bf f0 01 4f ff 10 00 f1 4b 01 00 54 c9 84 40 f8 23 3d 40 92 24 7d 50 d3 25 bd 60 d3 28 fd 70 d3 20 78 63 bc 21 78 64 bc 4a 1c 03 8b 4b 1c 04 8b 82 0d 40 ad a4 15 40 ad 50 f0 06 4f 98 f0 07 4f 71 f0 06 4f b9 f0 07 4f 82 0d 41 ad a4 15 41 ad 52 f0 06 4f 9a f0 07 4f 73 f0 06 4f bb f0 07 4f 82 0d 42 ad a4 15 42 ad 54 f0 06 4f 9c f0 07 4f 75 f0 06 4f bd f0 07 4f 82 0d 43 ad a4 15 43 ad 56 f0 06 4f 9e f0 07 4f 77 f0 06 4f bf f0 07 4f e7 10 00 f1 cb 00 00 54 26 78 65 bc 27 78 68 bc 4c 1c 05 8b 4d 1c 08 8b ac ff ff 17 e7 10 00 b1 40 02 00 54 ca 24 40 78 20 78 6a bc 4a 1c 0a 8b 42 0d 40 ad 44 15 41 ad 50 f0 00 4f 71 f0 00 4f 92 f0 00 4f b3 f0 00 4f 42 0d 42 ad 44 15 43 ad 54 f0 00 4f 75 f0 00 4f 96 f0 00 4f b7 f0 00 4f e7 04 00 f1 01 fe ff 54 10 86 b8 4e 31 86 b9 4e 52 86 ba 4e 73 86 bb 4e 94 86 bc 4e b5 86 bd 4e d6 86 be 4e f7 86 bf 4e 10 28 9f 4c 14 28 00 4c 00 00 80 d2 02 00 00 14 00 00 80 92' end
          Y.simd_call_arm('sparse_indis_l1_32_i8mm',sparse_indis_l1_32_i8mm)
          jump(done); mark(genel_yol)
        end
        Y.simd_call_arm('sparse_indis_i8mm',sparse_indis_i8mm);jump(done);mark(fallback)
        local scalar_fallback=label()
        if e.yb_hazir then yb_cpu_dal(64,scalar_fallback) else
          generate({'!=',{'&',{'var','__t_cpu_cache',global=globals.__t_cpu_cache,type='u64'},{'num',64,type='u64'},type='u64',operand='u64'},{'num',0,type='u64'},type='i64',operand='u64'})
          jump(scalar_fallback,true)
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end

        local sparse_indis_dotprod='9f 00 00 f1 0b 07 00 54 9f 04 40 f2 c1 06 00 54 bf 00 00 f1 8d 06 00 54 bf 0c 40 f2 41 06 00 54 ff 00 00 f1 0b 06 00 54 8c fc 42 d3 ff 00 0c eb ac 05 00 54 ed 03 06 aa ee 03 07 aa aa f4 7e d3 0b 00 80 d2 01 e4 04 4f 70 44 c1 ac 72 4c c1 ac 18 04 00 4f 19 04 00 4f 1a 04 00 4f 1b 04 00 4f e6 03 0d aa e8 03 0e aa 4f 08 0b 8b 1f 01 00 f1 40 02 00 54 cc 24 40 78 29 78 6c b8 87 3d 0a 9b 20 0d 04 4e 00 1c 21 6e e2 0c 40 ad 50 94 80 4e 58 94 81 4e 71 94 80 4e 79 94 81 4e e2 0c 41 ad 52 94 80 4e 5a 94 81 4e 73 94 80 4e 7b 94 81 4e 08 05 00 f1 01 fe ff 54 10 86 b8 6e 31 86 b9 6e 52 86 ba 6e 73 86 bb 6e 10 44 81 ac 12 4c 81 ac 6b 41 00 91 7f 01 05 eb 8b fb ff 54 00 00 80 d2 02 00 00 14 00 00 80 92'
        Y.simd_call_arm('sparse_indis_dotprod',sparse_indis_dotprod);jump(done);mark(scalar_fallback)
        generate({'call','__t_seyrek_blok_indis_düz',e[3],type='i64'})
        mark(done);return
      end
      generate({'call','__t_seyrek_blok_indis_düz',e[3],type='i64'});return
    end
    if special=='seyrek_blok_u8_i8_i32' then
      if not arm and instruction=='auto' then
        local fallback,done=label(),label()
        H.x64_cpu_dal(4,fallback)
        instruction='avx2';generate(e);instruction='auto';jump(done);mark(fallback)
        generate({'call','__t_seyrek_blok_düz',e[3],type='i64'});mark(done);return
      end
      if not arm and (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw') then

        Y.args_push(e)
        local sparse_avx2='48 8b 44 24 50 4c 8b 44 24 20 4c 8b 14 24 48 83 7c 24 10 00 0f 8c 2b 01 00 00 48 f7 44 24 10 03 00 00 00 0f 85 1c 01 00 00 4d 85 d2 0f 8e 13 01 00 00 49 f7 c2 0f 00 00 00 0f 85 06 01 00 00 48 8b 4c 24 40 48 8b 54 24 30 4c 8b 4c 24 10 c5 fd ef c0 c5 f5 ef c9 c5 ed ef d2 c5 e5 ef db 4d 85 c9 74 60 44 8b 19 45 85 db 74 46 c4 c1 79 6e e3 c5 f9 70 e4 00 c4 e2 7d 30 e4 c4 e2 7d 20 2a c5 d5 f5 ec c5 fd fe c5 c4 e2 7d 20 6a 10 c5 d5 f5 ec c5 f5 fe cd c4 e2 7d 20 6a 20 c5 d5 f5 ec c5 ed fe d5 c4 e2 7d 20 6a 30 c5 d5 f5 ec c5 e5 fe dd 4c 8b 1c 24 4a 8d 14 9a 48 83 c1 04 49 83 e9 04 75 a0 c4 e2 7d 02 c0 c4 e3 7d 39 c4 01 c5 f9 6c c4 c4 c1 79 fe 00 c5 fa 7f 00 c4 e2 75 02 c9 c4 e3 7d 39 cc 01 c5 f1 6c cc c4 c1 71 fe 48 10 c5 fa 7f 48 10 c4 e2 6d 02 d2 c4 e3 7d 39 d4 01 c5 e9 6c d4 c4 c1 69 fe 50 20 c5 fa 7f 50 20 c4 e2 65 02 db c4 e3 7d 39 dc 01 c5 e1 6c dc c4 c1 61 fe 58 30 c5 fa 7f 58 30 48 83 44 24 30 40 48 83 c0 40 49 83 c0 40 49 83 ea 10 0f 85 fe fe ff ff 31 c0 eb 07 48 c7 c0 ff ff ff ff c5 f8 77 48 83 c4 60'
        hex(sparse_avx2);return
      end

      if arm and instruction=='neon' then
        local fallback,done=label(),label()
        if e.yb_hazir then yb_cpu_dal(512,fallback) else
          generate({'!=',{'&',{'var','__t_cpu_cache',global=globals.__t_cpu_cache,type='u64'},{'num',512,type='u64'},type='u64',operand='u64'},{'num',0,type='u64'},type='i64',operand='u64'})
          jump(fallback,true)
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        local sparse_i8mm='9f 00 00 f1 cb 07 00 54 9f 04 40 f2 81 07 00 54 bf 00 00 f1 4d 07 00 54 bf 0c 40 f2 01 07 00 54 aa f4 7e d3 0b 00 80 d2 bf 10 40 f2 c1 03 00 54 70 28 df 4c 74 28 df 4c e6 03 01 aa 47 08 0b 8b e8 03 04 aa 48 02 00 b4 c9 44 40 b8 a9 01 00 34 20 0d 04 4e e1 20 40 4c ec 00 01 91 10 9c 81 4e 11 9c 82 4e 12 9c 83 4e 13 9c 84 4e 81 21 40 4c 14 9c 81 4e 15 9c 82 4e 16 9c 83 4e 17 9c 84 4e e7 00 0a 8b 08 11 00 f1 01 fe ff 54 10 28 9f 4c 14 28 9f 4c 6b 81 00 91 7f 01 05 eb ab fc ff 54 15 00 00 14 70 28 df 4c e6 03 01 aa 47 08 0b 8b e8 03 04 aa 88 01 00 b4 c9 44 40 b8 e9 00 00 34 20 0d 04 4e e1 20 40 4c 10 9c 81 4e 11 9c 82 4e 12 9c 83 4e 13 9c 84 4e e7 00 0a 8b 08 11 00 f1 c1 fe ff 54 10 28 9f 4c 6b 41 00 91 7f 01 05 eb ab fd ff 54 00 00 80 d2 02 00 00 14 00 00 80 92'
        hex(sparse_i8mm);jump(done);mark(fallback)
        generate({'call','__t_seyrek_blok_düz',e[3],type='i64'})
        mark(done);return
      end
      generate({'call','__t_seyrek_blok_düz',e[3],type='i64'});return
    end
    if special=='yoğun_blok_u8_i8_i32' then

      if arm and instruction=='neon' then
        local fallback,done=label(),label()
        if e.yb_hazir then yb_cpu_dal(64,fallback) else
        generate({'!=',{'&',{'var','__t_cpu_cache',global=globals.__t_cpu_cache,type='u64'},{'num',64,type='u64'},type='u64',operand='u64'},{'num',0,type='u64'},type='i64',operand='u64'})
        jump(fallback,true)
        end
        if not e.yb_hazir then
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        local yogun_blok_dotprod='04 09 f8 b7 9f 08 40 f2 c1 08 00 54 bf 00 00 f1 8d 08 00 54 bf 0c 40 f2 41 08 00 54 01 e4 04 4f e8 03 05 aa 70 28 df 4c 14 04 00 4f 15 04 00 4f 16 04 00 4f 17 04 00 4f e6 03 01 aa 87 40 00 f1 cb 03 00 54 c0 04 c1 3c 00 1c 21 6e 58 64 40 ad 5a 6c 41 ad 5c 74 42 ad 5e 7c 43 ad 10 e3 80 4f 94 e3 a0 4f 31 e3 80 4f b5 e3 a0 4f 52 e3 80 4f d6 e3 a0 4f 73 e3 80 4f f7 e3 a0 4f 58 64 44 ad 5a 6c 45 ad 5c 74 46 ad 5e 7c 47 ad 10 eb 80 4f 94 eb a0 4f 31 eb 80 4f b5 eb a0 4f 52 eb 80 4f d6 eb a0 4f 73 eb 80 4f f7 eb a0 4f 42 00 04 91 e7 40 00 f1 8a fc ff 54 ff 20 00 b1 01 02 00 54 c0 84 40 fc 00 1c 21 2e 58 64 40 ad 5a 6c 41 ad 5c 74 42 ad 5e 7c 43 ad 10 e3 80 4f 94 e3 a0 4f 31 e3 80 4f b5 e3 a0 4f 52 e3 80 4f d6 e3 a0 4f 73 e3 80 4f f7 e3 a0 4f 42 00 02 91 10 86 b4 4e 31 86 b5 4e 52 86 b6 4e 73 86 b7 4e 10 28 9f 4c 08 41 00 f1 81 f8 ff 54 00 00 80 d2 02 00 00 14 00 00 80 92'; if Y.cekirdek_hiza>0 then local d=(-#code)%Y.cekirdek_hiza; for _=1,d//4 do u32(0xd503201f) end end; hex(yogun_blok_dotprod)
        jump(done);mark(fallback)
        generate({'call','__t_yoğun_blok_düz',e[3],type='i64'})
        mark(done);return
      end
      generate({'call','__t_yoğun_blok_düz',e[3],type='i64'});return
    end
    if special=='karışım_i32' then

      if arm and instruction=='neon' then
        if not e.yb_hazir then
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        hex('a3 03 f8 b7 7f 0c 40 f2 61 03 00 54 bf 00 00 f1 2d 03 00 54 c3 02 00 b4 00 04 00 4f 01 04 00 4f 02 04 00 4f 03 04 00 4f e6 03 01 aa e7 03 04 aa e8 03 05 aa e9 84 40 f8 24 0d 04 4e d0 28 40 4c c6 00 02 8b 00 96 a4 4e 21 96 a4 4e 42 96 a4 4e 63 96 a4 4e 08 05 00 f1 e1 fe ff 54 00 28 9f 4c 21 00 01 91 63 40 00 d1 eb ff ff 17 00 00 80 d2 02 00 00 14 00 00 80 92');return
      end
      generate({'call','__t_karışım_düz',e[3],type='i64'});return
    end
    if special=='vektör_topla_çıkar_i16' or special=='vektör_topla_çıkar_i32' then

      local word=special=='vektör_topla_çıkar_i16'
      if arm and instruction=='neon' then
        if not e.yb_hazir then
          Y.args_push(e)
          for r=#e[3]-1,0,-1 do pop(r) end
        end
        hex(word and '84 03 f8 b7 9f 80 00 f1 eb 01 00 54 20 20 df 4c 44 20 df 4c 70 20 df 4c 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 00 84 70 6e 21 84 71 6e 42 84 72 6e 63 84 73 6e 00 20 9f 4c 84 80 00 d1 f1 ff ff 17 24 01 00 b4 25 24 c0 78 46 24 c0 78 67 24 c0 78 a5 00 06 0b a5 00 07 4b 05 24 00 78 84 04 00 d1 f8 ff ff 17 00 00 80 d2 02 00 00 14 00 00 80 92' or '84 03 f8 b7 9f 40 00 f1 eb 01 00 54 20 20 df 4c 44 20 df 4c 70 20 df 4c 00 84 a4 4e 21 84 a5 4e 42 84 a6 4e 63 84 a7 4e 00 84 b0 6e 21 84 b1 6e 42 84 b2 6e 63 84 b3 6e 00 20 9f 4c 84 40 00 d1 f1 ff ff 17 24 01 00 b4 25 44 40 b8 46 44 40 b8 67 44 40 b8 a5 00 06 0b a5 00 07 4b 05 44 00 b8 84 04 00 d1 f8 ff ff 17 00 00 80 d2 02 00 00 14 00 00 80 92');return
      end
      generate({'call',word and '__t_topla_çıkar_i16_düz' or '__t_topla_çıkar_i32_düz',e[3],type='i64'});return
    end
    if instruction=='auto' and (special=='vektör_topla_i8_i16' or special=='vektör_çıkar_i8_i16' or special=='böl_ekle_i32_u8' or special=='nokta_u8_i8_i32' or special=='karışım4_i32' or special=='kaydır_kırp_i16_u8' or special=='vektör_topla_i32' or special=='vektör_topla_i16' or special=='vektör_çıkar_i16' or special=='vektör_enbüyük_i16' or special=='vektör_topla_i16_i32' or special=='yoğun_i16' or special=='ekle_relu512_i32_i16' or special=='havuz_i16' or special=='taş_havuz_i16' or special=='taşlar_havuz_i16' or special=='nokta8_i16' or special=='nokta_u8_i8' or special=='katla_u8_i8_i32' or special=='kırp_i32_u8' or special=='kare_kırp_i16_u8') then

      local done=label();local choices=Y.avx512_auto and ((special=='böl_ekle_i32_u8' and {{15,'avx512'},{7,'avx2'}}) or (special=='nokta_u8_i8_i32' and {{31,'avx512bw'},{7,'avx2'}}) or (special=='karışım4_i32' and {{15,'avx512'},{7,'avx2'}}) or (special=='kaydır_kırp_i16_u8' and {{31,'avx512bw'},{7,'avx2'}}) or (special=='kırp_i32_u8' and {{15,'avx512'},{7,'avx2'}}) or (special=='kare_kırp_i16_u8' and {{31,'avx512bw'},{7,'avx2'}}) or (special=='nokta_u8_i8' and {{31,'avx512bw'},{7,'avx2'}}) or (special=='katla_u8_i8_i32' and {{15,'avx512'},{7,'avx2'}}) or special=='vektör_topla_i32' and {{15,'avx512'},{7,'avx2'}} or (special=='nokta8_i16' and {{7,'avx2'}} or {{31,'avx512bw'},{7,'avx2'}})) or {{7,'avx2'}}
      for _,choice in ipairs(choices) do
        local next_label=label()

        H.x64_cpu_dal(({[7]=4,[15]=8,[31]=16})[choice[1]] or choice[1],next_label)
        instruction=choice[2];generate(e);instruction='auto';jump(done);mark(next_label)
      end
      instruction='sse2';generate(e);instruction='auto';mark(done);return
    end
    if special=='böl_ekle_i32_u8' and instruction~='scalar' then
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 4 or 9);pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local profile=instruction=='avx512bw' and 'avx512' or instruction
      local bad,loop,tail,scalar,done,exit=label(),label(),label(),label(),label(),label()

      local snippets={
        init_neon='05 00 b0 d2 a5 08 c3 9a a4 0c 04 4e 65 0c 04 4e 86 0c 04 4e',
        body_neon='20 00 c0 3d 01 04 21 4f 00 1c 21 6e 00 84 a1 6e 02 c0 a4 2e 03 c0 a4 6e 42 04 61 6f 63 04 61 6f 42 28 a1 0e 62 28 a1 4e 40 94 a5 6e 00 3c a5 4e 42 84 a0 6e 42 1c 21 6e 42 84 a1 6e 42 84 a6 4e 40 28 61 0e 00 28 21 0e 00 00 00 bd',
        tail_neon='26 44 80 b8 c6 0c c3 9a c6 00 04 8b 06 14 00 38 42 04 00 d1',
        prepare_x64='66 48 0f 6e ea 49 89 c3 b8 00 00 00 80 31 d2 49 f7 f0 41 89 c2 66 48 0f 7e ea 4c 89 d8 41 bb ff 00 00 00',
        tail_x64='66 48 0f 6e c0 66 48 0f 6e ca 48 63 01 48 99 49 f7 f8 4c 01 c8 41 89 c2 66 48 0f 7e c0 66 48 0f 7e ca 44 88 10',
        init_sse2='f2 49 0f 2a e8 66 0f c6 ed 00 66 41 0f 6e e1 66 0f 70 e4 00 41 bb ff 00 00 00 66 41 0f 6e db 66 0f 70 db 00',
        body_sse2='f3 0f e6 01 f3 0f e6 49 08 66 0f 5e c5 66 0f 5e cd 66 0f e6 c0 66 0f e6 c9 66 0f 6c c1 66 0f fe c4 66 0f db c3 66 0f 6b c0 66 0f 67 c0 66 0f 7e 00',
        init_avx='c4 c1 d3 2a e8 c5 d1 c6 ed 00 c4 c1 79 6e e1 c5 f9 70 e4 00 41 bb ff 00 00 00 c4 c1 79 6e db c5 f9 70 db 00',
        body_avx='c5 fa e6 01 c5 fa e6 49 08 c5 f9 5e c5 c5 f1 5e cd c5 f9 e6 c0 c5 f9 e6 c9 c5 f9 6c c1 c5 f9 fe c4 c5 f9 db c3 c5 f9 6b c0 c5 f9 67 c0 c5 f9 7e 00',
        init_avx2='c4 c1 d3 2a e8 c4 e2 7d 19 ed c4 c1 79 6e e1 c5 f9 70 e4 00 41 bb ff 00 00 00 c4 c1 79 6e db c5 f9 70 db 00',
        body_avx2='c5 fe e6 01 c5 fd 5e c5 c5 fd e6 c0 c5 f9 fe c4 c5 f9 db c3 c5 f9 6b c0 c5 f9 67 c0 c5 f9 7e 00',
        init_avx512='41 ff c8 c4 c1 79 6e e8 62 f2 7d 48 58 ed 41 ff c0 c4 c1 79 6e e2 62 f2 7d 48 58 e4',
        body_avx512='62 f1 7e 48 6f 01 62 f1 75 48 72 e0 1f 62 f1 7d 48 ef c1 62 f1 7d 48 fa c1 62 f1 e5 48 73 d0 20 62 f1 fd 48 f4 d4 62 f1 e5 48 f4 dc 62 f1 ed 48 73 d2 1f 62 f1 e5 48 73 d3 1f 62 f1 7d 48 70 d2 88 62 f1 7d 48 70 db 88 62 f1 6d 48 62 d3 62 f2 6d 48 40 dd 62 f1 65 48 fe da 62 f1 7d 48 fa c3 62 f3 7d 48 1f cd 06 62 f1 7d 48 fa c0 62 f3 7d c9 25 c0 ff 62 f1 6d 48 fa d0 62 f1 6d 48 ef d1 62 f1 6d 48 fa d1 c4 c1 79 6e c1 62 f2 7d 48 58 c0 62 f1 6d 48 fe d0 62 f2 7e 48 31 10',
      }
      if arm then
        u32(0xf100005f);condition_branch(bad,11,0);u32(0xf100047f);condition_branch(bad,11,0)
        immediate(2147483647,5);u32(0xeb05007f);condition_branch(bad,12,0)
      else
        hex('48 85 d2');condition_branch(bad,0,0x88);hex('49 83 f8 01');condition_branch(bad,0,0x8c)
        hex('49 81 f8 ff ff ff 7f');condition_branch(bad,0,0x8f);if profile=='avx512' then hex(snippets.prepare_x64) end
      end
      hex(snippets['init_'..profile]);local width=profile=='avx512' and 16 or 4
      mark(loop)
      if arm then u32(0xf100005f | (width<<10));condition_branch(tail,11,0)
      else hex('48 83 fa');bytes(string.char(width));condition_branch(tail,0,0x8c) end
      hex(snippets['body_'..profile])
      if arm then u32(0x91000000 | (width<<10));u32(0x91000021 | ((width*4)<<10));u32(0xd1000042 | (width<<10))
      else hex('48 83 c0');bytes(string.char(width));hex('48 83 c1');bytes(string.char(width*4));hex('48 83 ea');bytes(string.char(width)) end
      jump(loop);mark(tail);if not arm and profile~='sse2' then hex('c5 f8 77') end
      mark(scalar)
      if arm then u32(0xf100005f);condition_branch(done,13,0)
      else hex('48 85 d2');condition_branch(done,0,0x8e) end
      hex(snippets['tail_'..(arm and 'neon' or 'x64')])
      if not arm then hex('48 ff c0 48 83 c1 04 48 ff ca') end
      jump(scalar);mark(done);generate({'num',0});jump(exit);mark(bad);generate({'num',-1});mark(exit);return
    end
    if arm and instruction=='neon' and special=='nokta_u8_i8_i32' then
      local dp_fallback,fallback,done=label(),label(),label()
      if e.yb_hazir then yb_cpu_dal(512,dp_fallback) else
        generate({'!=',{'&',{'var','__t_cpu_cache',global=globals.__t_cpu_cache,type='u64'},{'num',512,type='u64'},type='u64',operand='u64'},{'num',0,type='u64'},type='i64',operand='u64'})
        jump(dp_fallback,true)
      end;instruction='i8mm';generate(e);instruction='neon';jump(done);mark(dp_fallback)
      if e.yb_hazir then yb_cpu_dal(64,fallback) else
        generate({'!=',{'&',{'var','__t_cpu_cache',global=globals.__t_cpu_cache,type='u64'},{'num',64,type='u64'},type='u64',operand='u64'},{'num',0,type='u64'},type='i64',operand='u64'})
        jump(fallback,true)
      end;instruction='dotprod';generate(e);instruction='neon';jump(done);mark(fallback)
      instruction='neon-base';generate(e);instruction='neon';mark(done);return
    end

    if special=='nokta_u8_i8_i32' and instruction~='scalar' then
      if not e.yb_hazir then
        Y.args_push(e);pop(2);pop(1);pop(0)
      end
      local profile=instruction=='avx512' and 'avx2' or (instruction=='neon-base' and 'neon' or instruction)
      local loop,tail,scalar,done,zero,exit=label(),label(),label(),label(),label(),label()
      local snippets={
        init_i8mm='06 04 00 4f',
        body_i8mm='00 00 c0 3d 21 00 c0 3d 06 9c 81 4e',
        sum_i8mm='c6 b8 b1 4e c3 2c 04 4e',
        init_dotprod='06 04 00 4f 07 04 00 4f 22 e4 00 4f 03 e4 04 4f',
        body_dotprod='00 00 c0 3d 21 00 c0 3d 00 1c 23 6e 06 94 81 4e 47 94 81 4e',
        sum_dotprod='e7 54 27 4f c6 84 a7 4e c6 b8 b1 4e c3 2c 04 4e',
        init_neon='06 04 00 4f',
        body_neon='00 00 c0 3d 21 00 c0 3d 02 a4 08 2f 03 a4 08 6f 24 a4 08 0f 25 a4 08 4f 40 c0 64 0e 40 80 64 4e 60 80 65 0e 60 80 65 4e c6 84 a0 4e',
        sum_neon='c6 b8 b1 4e c3 2c 04 4e',
        init_sse2='66 0f ef ed',
        body_sse2='f3 41 0f 6f 02 f3 41 0f 6f 0b 66 0f ef d2 66 0f 6f d8 66 0f 60 c2 66 0f 68 da 66 0f 64 d1 66 0f 6f e1 66 0f 60 ca 66 0f 68 e2 66 0f f5 c1 66 0f f5 dc 66 0f fe c3 66 0f fe e8',
        sum_sse2='66 0f 6f c5 66 0f 73 d8 08 66 0f fe e8 66 0f 6f c5 66 0f 73 d8 04 66 0f fe e8 66 41 0f 7e e8',
        init_avx='c5 d1 ef ed',
        body_avx='c4 c1 7a 6f 02 c4 c1 7a 6f 0b c5 e9 ef d2 c5 f9 68 da c5 f9 60 c2 c5 e9 64 d1 c5 f1 68 e2 c5 f1 60 ca c5 f9 f5 c1 c5 e1 f5 dc c5 f9 fe c3 c5 d1 fe e8',
        sum_avx='c5 f9 73 dd 08 c5 d1 fe e8 c5 f9 73 dd 04 c5 d1 fe e8 c4 c1 79 7e e8',
        init_avx2='c5 d1 ef ed',
        body_avx2='c4 c2 7d 30 02 c4 c2 7d 20 0b c5 fd f5 c1 c4 e3 7d 39 c1 01 c5 f9 fe c1 c5 d1 fe e8',
        sum_avx2='c5 f9 73 dd 08 c5 d1 fe e8 c5 f9 73 dd 04 c5 d1 fe e8 c4 c1 79 7e e8',
        init_avx512bw='62 f1 55 48 ef ed',
        body_avx512bw='62 d2 7d 48 30 02 62 d2 7d 48 20 0b 62 f1 7d 48 f5 c1 62 f1 55 48 fe e8',
        sum_avx512bw='62 f3 fd 48 3b e8 01 c5 d5 fe e8 c4 e3 7d 39 e8 01 c5 d1 fe e8 c5 f9 73 dd 08 c5 d1 fe e8 c5 f9 73 dd 04 c5 d1 fe e8 c4 c1 79 7e e8',
      }
      if arm then u32(0xf100005f);condition_branch(zero,13,0)
      else hex('48 85 d2');condition_branch(zero,0,0x8e);hex('49 89 c2 49 89 cb') end
      hex(snippets['init_'..profile]);local width=profile=='avx512bw' and 32 or 16
      mark(loop)
      if arm then u32(0xf100005f | (width<<10));condition_branch(tail,11,0)
      else hex('48 83 fa');bytes(string.char(width));condition_branch(tail,0,0x8c) end
      hex(snippets['body_'..profile])
      if arm then u32(0x91000000 | (width<<10));u32(0x91000021 | (width<<10));u32(0xd1000042 | (width<<10))
      else hex('49 83 c2');bytes(string.char(width));hex('49 83 c3');bytes(string.char(width));hex('48 83 ea');bytes(string.char(width)) end
      jump(loop);mark(tail);hex(snippets['sum_'..profile]);if not arm and profile~='sse2' then hex('c5 f8 77') end
      mark(scalar)
      if arm then
        u32(0xf100005f);condition_branch(done,13,0);u32(0x39400004);u32(0x39800025);u32(0x9b050c83)
        u32(0x91000400);u32(0x91000421);u32(0xd1000442)
      else
        hex('48 85 d2');condition_branch(done,0,0x8e)
        hex('41 0f b6 02 41 0f be 0b 0f af c1 41 01 c0 49 ff c2 49 ff c3 48 ff ca')
      end
      jump(scalar);mark(done);if arm then move_register(0,3) else move_register(0,8) end
      jump(exit);mark(zero);generate({'num',0});mark(exit);normalize('i32');return
    end
    if not arm and instruction~='scalar' and (special=='karışım4_i32' or special=='kaydır_kırp_i16_u8') then

      local mix=special=='karışım4_i32';local profile=instruction
      if mix and profile=='avx512bw' then profile='avx512'
      elseif not mix and profile=='avx512' then profile='avx2' end
      local snippets={
        mix_args='48 8b 84 24 90 00 00 00 48 8b 8c 24 80 00 00 00 48 8b 54 24 70 4c 8b 44 24 60 4c 8b 4c 24 50 4c 8b 54 24 40',
        mix_tail='44 8b 19 44 0f af 5c 24 30 44 8b 12 44 0f af 54 24 20 45 01 d3 45 8b 10 44 0f af 54 24 10 45 01 d3 45 8b 11 44 0f af 14 24 45 01 d3 44 89 18',
        mix_init_sse2='',
        mix_body_sse2='66 0f 6e 5c 24 30 66 0f 70 db 00 f3 0f 6f 09 66 0f 6f d1 66 0f f4 cb 66 0f 73 d2 20 66 0f f4 d3 66 0f 70 c9 88 66 0f 70 d2 88 66 0f 62 ca 66 0f 6f c1 66 0f 6e 5c 24 20 66 0f 70 db 00 f3 0f 6f 0a 66 0f 6f d1 66 0f f4 cb 66 0f 73 d2 20 66 0f f4 d3 66 0f 70 c9 88 66 0f 70 d2 88 66 0f 62 ca 66 0f fe c1 66 0f 6e 5c 24 10 66 0f 70 db 00 f3 41 0f 6f 08 66 0f 6f d1 66 0f f4 cb 66 0f 73 d2 20 66 0f f4 d3 66 0f 70 c9 88 66 0f 70 d2 88 66 0f 62 ca 66 0f fe c1 66 0f 6e 1c 24 66 0f 70 db 00 f3 41 0f 6f 09 66 0f 6f d1 66 0f f4 cb 66 0f 73 d2 20 66 0f f4 d3 66 0f 70 c9 88 66 0f 70 d2 88 66 0f 62 ca 66 0f fe c1 f3 0f 7f 00',
        mix_init_avx='',
        mix_body_avx='c5 f9 6e 5c 24 30 c5 f9 70 db 00 c5 fa 6f 09 c5 e9 73 d1 20 c5 f1 f4 cb c5 e9 f4 d3 c5 f9 70 c9 88 c5 f9 70 d2 88 c5 f1 62 ca c5 f9 6f c1 c5 f9 6e 5c 24 20 c5 f9 70 db 00 c5 fa 6f 0a c5 e9 73 d1 20 c5 f1 f4 cb c5 e9 f4 d3 c5 f9 70 c9 88 c5 f9 70 d2 88 c5 f1 62 ca c5 f9 fe c1 c5 f9 6e 5c 24 10 c5 f9 70 db 00 c4 c1 7a 6f 08 c5 e9 73 d1 20 c5 f1 f4 cb c5 e9 f4 d3 c5 f9 70 c9 88 c5 f9 70 d2 88 c5 f1 62 ca c5 f9 fe c1 c5 f9 6e 1c 24 c5 f9 70 db 00 c4 c1 7a 6f 09 c5 e9 73 d1 20 c5 f1 f4 cb c5 e9 f4 d3 c5 f9 70 c9 88 c5 f9 70 d2 88 c5 f1 62 ca c5 f9 fe c1 c5 fa 7f 00',
        mix_init_avx2='c4 e2 7d 58 54 24 30 c4 e2 7d 58 5c 24 20 c4 e2 7d 58 64 24 10 c4 e2 7d 58 2c 24',
        mix_body_avx2='c4 e2 6d 40 01 c4 e2 65 40 0a c5 fd fe c1 c4 c2 5d 40 08 c5 fd fe c1 c4 c2 55 40 09 c5 fd fe c1 c5 fe 7f 00',
        mix_init_avx512='62 f2 7d 48 58 54 24 0c 62 f2 7d 48 58 5c 24 08 62 f2 7d 48 58 64 24 04 62 f2 7d 48 58 2c 24',
        mix_body_avx512='62 f2 6d 48 40 01 62 f2 65 48 40 0a 62 f1 7d 48 fe c1 62 d2 5d 48 40 08 62 f1 7d 48 fe c1 62 d2 55 48 40 09 62 f1 7d 48 fe c1 62 f1 7e 48 7f 00',
        clip_init_sse2='66 41 0f 6e e0 66 41 0f 6e d1 f2 0f 70 d2 00 66 0f 70 d2 00 66 0f ef c9',
        clip_body_sse2='f3 41 0f 6f 03 66 0f e1 c4 66 0f ee c1 66 0f ea c2 66 0f 67 c1 66 0f d6 00',
        clip_init_avx='c4 c1 79 6e e0 c4 c1 79 6e d1 c5 fb 70 d2 00 c5 f9 70 d2 00 c5 f1 ef c9',
        clip_body_avx='c4 c1 7a 6f 03 c5 f9 e1 c4 c5 f9 ee c1 c5 f9 ea c2 c5 f9 67 c1 c5 f9 d6 00',
        clip_init_avx2='c4 c1 79 6e e0 c4 c1 79 6e d1 c4 e2 7d 79 d2 c5 f5 ef c9',
        clip_body_avx2='c4 c1 7e 6f 03 c5 fd e1 c4 c5 fd ee c1 c5 fd ea c2 c5 fd 67 c0 c4 e3 fd 00 c0 d8 c5 fa 7f 00',
        clip_init_avx512bw='c4 c1 79 6e e0 c4 c1 79 6e d1 62 f2 7d 48 79 d2 62 f1 75 48 ef c9',
        clip_body_avx512bw='62 d1 ff 48 6f 03 62 f1 7d 48 e1 c4 62 f1 7d 48 ee c1 62 f1 7d 48 ea c2 62 f2 7e 48 10 00',
        clip_tail='45 0f bf 13 41 d3 fa 45 31 c0 45 85 d2 45 0f 4c d0 45 39 ca 45 0f 4f d1 44 88 10',
      }
      Y.args_push(e)
      local bad,loop,tail,scalar,done,exit=label(),label(),label(),label(),label(),label()
      if mix then

        hex(snippets.mix_args);hex('4d 85 d2');condition_branch(bad,0,0x88)
        hex(snippets['mix_init_'..profile])
        local width=profile=='avx512' and 16 or (profile=='avx2' and 8 or 4)
        mark(loop);hex('49 83 fa');bytes(string.char(width));condition_branch(tail,0,0x8c)
        hex(snippets['mix_body_'..profile])
        for _,prefix in ipairs({'48 83 c0','48 83 c1','48 83 c2','49 83 c0','49 83 c1'}) do hex(prefix);bytes(string.char(width*4)) end
        hex('49 83 ea');bytes(string.char(width));jump(loop)
        mark(tail);if profile~='sse2' then hex('c5 f8 77') end
        hex('4c 89 54 24 40')
        mark(scalar);hex('48 83 7c 24 40 00');condition_branch(done,0,0x8e)
        hex(snippets.mix_tail)
        hex('48 83 c0 04 48 83 c1 04 48 83 c2 04 49 83 c0 04 49 83 c1 04 48 ff 4c 24 40');jump(scalar)
      else
        pop(9);pop(8);pop(2);pop(1);pop(0)
        hex('48 85 d2');condition_branch(bad,0,0x88)
        hex('49 83 f8 0f');condition_branch(bad,0,0x87)
        hex('49 81 f9 ff 00 00 00');condition_branch(bad,0,0x87)
        hex(snippets['clip_init_'..profile]);hex('49 89 cb 4c 89 c1')
        local width=profile=='avx512bw' and 32 or (profile=='avx2' and 16 or 8)
        mark(loop);hex('48 83 fa');bytes(string.char(width));condition_branch(tail,0,0x8c)
        hex(snippets['clip_body_'..profile])
        hex('48 83 c0');bytes(string.char(width));hex('49 83 c3');bytes(string.char(width*2));hex('48 83 ea');bytes(string.char(width));jump(loop)
        mark(tail);if profile~='sse2' then hex('c5 f8 77') end
        mark(scalar);hex('48 85 d2');condition_branch(done,0,0x8e)
        hex(snippets.clip_tail);hex('48 ff c0 49 83 c3 02 48 ff ca');jump(scalar)
      end
      mark(done);generate({'num',0});jump(exit);mark(bad);generate({'num',-1});mark(exit)
      if mix then hex('48 81 c4 a0 00 00 00') end
      return
    end

    if special=='kırp_çift_i32_u8' then

      if instruction=='auto' then
        local done=label()
        local choices=Y.avx512_auto and {{15,'avx512'},{7,'avx2'},{3,'avx'}} or {{7,'avx2'},{3,'avx'}}
        for _,choice in ipairs(choices) do
          local next_label=label()
          generate({'==',{'&',{'var','__t_cpu_cache',global=globals.__t_cpu_cache,type='u64'},{'num',choice[1],type='u64'},type='u64',operand='u64'},{'num',choice[1],type='u64'},type='i64',operand='u64'})
          jump(next_label,true);instruction=choice[2];generate(e);instruction='auto';jump(done);mark(next_label)
        end
        instruction='sse2';generate(e);instruction='auto';mark(done);return
      end
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local bad,loop,tail,scalar,done,exit=label(),label(),label(),label(),label(),label()
      local profile=instruction=='avx512bw' and 'avx512' or instruction
      local width=profile=='avx512' and 16 or (profile=='avx2' and 8 or 4)
      local snippets={
        init_neon='e5 03 03 4b a4 0c 04 4e 02 04 00 4f e3 07 07 4f e6 1f 80 52',
        body_neon='20 00 c0 3d 00 44 a4 4e 00 64 a2 4e 00 6c a3 4e 00 28 61 0e 01 28 21 0e 01 00 00 bd 00 9c 60 0e 00 84 08 0f 80 00 00 bd',
        body16_neon='20 04 40 ad 25 18 41 ad 00 44 a4 4e 21 44 a4 4e a5 44 a4 4e c6 44 a4 4e 00 28 61 2e 20 28 61 6e a5 28 61 2e c5 28 61 6e 00 48 21 2e a0 48 21 6e 00 00 80 3d 01 c0 20 2e 05 c0 20 6e 21 58 05 4e 81 00 80 3d',
        scalar_neon='25 00 40 b9 a5 28 c3 1a bf 00 00 71 a5 c0 9f 1a e6 1f 80 52 bf 00 06 6b a5 d0 86 1a 05 00 00 39 a5 7c 05 1b a5 7c 08 53 85 00 00 39',
        init_sse2='66 0f ef d2 66 0f 75 db 66 0f 71 d3 08 66 41 0f 6e e0',
        body_sse2='f3 41 0f 6f 02 66 0f e2 c4 66 0f 6f c8 66 0f 66 ca 66 0f db c1 66 0f 6b c0 66 0f ea c3 66 0f 6f c8 66 0f 67 c9 66 0f 7e 08 66 0f d5 c0 66 0f 71 d0 08 66 0f 67 c0 66 41 0f 7e 01',
        init_avx='c5 e9 ef d2 c5 e1 75 db c5 e1 71 d3 08 c4 c1 79 6e e0',
        body_avx='c4 c1 7a 6f 02 c5 f9 e2 c4 c5 f9 66 ca c5 f9 db c1 c5 f9 6b c0 c5 f9 ea c3 c5 f9 67 c8 c5 f9 7e 08 c5 f9 d5 c0 c5 f9 71 d0 08 c5 f9 67 c0 c4 c1 79 7e 01',
        init_avx2='c5 ed ef d2 41 bb ff 00 00 00 c4 c1 79 6e db c4 e2 7d 58 db c4 c1 79 6e e0',
        body_avx2='c4 c1 7e 6f 02 c5 fd e2 c4 c4 e2 7d 3d c2 c4 e2 7d 39 c3 c5 fd 6b c0 c4 e3 fd 00 c0 d8 c5 f9 67 c8 c5 f9 d6 08 c5 f9 d5 c0 c5 f9 71 d0 08 c5 f9 67 c0 c4 c1 79 d6 01',
        init_avx512='62 f1 6d 48 ef d2 41 bb ff 00 00 00 62 d2 7d 48 7c db c4 c1 79 6e e0',
        body_avx512='62 d1 7e 48 6f 02 62 f1 7d 48 e2 c4 62 f2 7d 48 3d c2 62 f2 7d 48 39 c3 62 f2 7e 48 33 c0 c5 fd 67 c8 c4 e3 fd 00 c9 d8 c5 fa 7f 08 c5 fd d5 c0 c5 fd 71 d0 08 c5 fd 67 c0 c4 e3 fd 00 c0 d8 c4 c1 7a 7f 01',
        scalar_x64='45 8b 1a 41 d3 fb 45 31 c0 45 85 db 45 0f 4c d8 41 b8 ff 00 00 00 45 39 c3 45 0f 4f d8 44 88 18 45 0f af db 41 c1 eb 08 45 88 19',
      }
      if arm then
        u32(0xf100005f);condition_branch(bad,11,0)
        u32(0xf1007c7f);condition_branch(bad,8,0)
        u32(0x8b020004)
      else
        hex('48 85 d2');condition_branch(bad,0,0x88)
        hex('49 83 f8 1f');condition_branch(bad,0,0x87)
        hex('4c 8d 0c 10 49 89 ca')
      end
      if profile~='scalar' then hex(assert(snippets['init_'..profile])) end
      if not arm then hex('4c 89 c1') end
      if profile~='scalar' then
        if arm then
          local loop16,tail16=label(),label()
          u32(0xf1004042);condition_branch(tail16,11,0)
          mark(loop16)
          hex(snippets.body16_neon)
          u32(0x91004000);u32(0x91004084);u32(0x91010021);u32(0xf1004042)
          condition_branch(loop16,10,0)
          mark(tail16);u32(0xb1004042);condition_branch(done,0,0)
        end
        mark(loop)
        if arm then u32(0xf100005f | (width<<10));condition_branch(tail,11,0)
        else hex('48 83 fa');bytes(string.char(width));condition_branch(tail,0,0x8c) end
        hex(assert(snippets['body_'..profile]))
        if arm then
          u32(0x91000000 | (width<<10));u32(0x91000084 | (width<<10));u32(0x91000021 | ((width*4)<<10));u32(0xd1000042 | (width<<10))
        else
          hex('48 83 c0');bytes(string.char(width));hex('49 83 c1');bytes(string.char(width));hex('49 83 c2');bytes(string.char(width*4));hex('48 83 ea');bytes(string.char(width))
        end
        jump(loop);mark(tail);if not arm and profile~='sse2' then hex('c5 f8 77') end
      end
      mark(scalar)
      if arm then u32(0xf100005f);condition_branch(done,13,0)
      else hex('48 85 d2');condition_branch(done,0,0x8e) end
      hex(snippets['scalar_'..(arm and 'neon' or 'x64')])
      if arm then u32(0x91000400);u32(0x91000484);u32(0x91001021);u32(0xd1000442)
      else hex('48 ff c0 49 ff c1 49 83 c2 04 48 ff ca') end
      jump(scalar);mark(done);generate({'num',0});jump(exit);mark(bad);generate({'num',-1});mark(exit);return
    end
    if special=='çarp_kırp_i16_u8' then
      if instruction=='auto' then
        local done=label()
        local choices=Y.avx512_auto and {{31,'avx512bw'},{7,'avx2'},{3,'avx'}} or {{7,'avx2'},{3,'avx'}}
        for _,choice in ipairs(choices) do
          local next_label=label()
          generate({'==',{'&',{'var','__t_cpu_cache',global=globals.__t_cpu_cache,type='u64'},{'num',choice[1],type='u64'},type='u64',operand='u64'},{'num',choice[1],type='u64'},type='i64',operand='u64'})
          jump(next_label,true);instruction=choice[2];generate(e);instruction='auto';jump(done);mark(next_label)
        end
        instruction='sse2';generate(e);instruction='auto';mark(done);return
      end
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local bad,loop,tail,scalar,done,exit=label(),label(),label(),label(),label(),label()
      local profile=instruction=='avx512' and 'avx2' or instruction
      local width=profile=='avx512bw' and 32 or (profile=='avx2' and 16 or 8)
      local snippets={
        init_sse2='66 0f ef d2 66 0f 75 db 66 0f 71 d3 08',
        body_sse2='f3 0f 6f 01 f3 0f 6f 0a 66 0f ee c2 66 0f ee ca 66 0f ea c3 66 0f ea cb 66 0f d5 c1 66 0f 71 d0 08 66 0f 67 c0 66 0f d6 00',
        init_avx='c5 e9 ef d2 c5 e1 75 db c5 e1 71 d3 08',
        body_avx='c5 fa 6f 01 c5 fa 6f 0a c5 f9 ee c2 c5 f1 ee ca c5 f9 ea c3 c5 f1 ea cb c5 f9 d5 c1 c5 f9 71 d0 08 c5 f9 67 c0 c5 f9 d6 00',
        init_avx2='c5 ed ef d2 c5 e5 75 db c5 e5 71 d3 08',
        body_avx2='c5 fe 6f 01 c5 fe 6f 0a c5 fd ee c2 c5 f5 ee ca c5 fd ea c3 c5 f5 ea cb c5 fd d5 c1 c5 fd 71 d0 08 c5 fd 67 c0 c4 e3 fd 00 c0 d8 c5 fa 7f 00',
        init_avx512bw='62 f1 6d 48 ef d2 41 b9 ff 00 00 00 62 d2 7d 48 7b d9',
        body_avx512bw='62 f1 ff 48 6f 01 62 f1 ff 48 6f 0a 62 f1 7d 48 ee c2 62 f1 75 48 ee ca 62 f1 7d 48 ea c3 62 f1 75 48 ea cb 62 f1 7d 48 d5 c1 62 f1 7d 48 71 d0 08 62 f2 7e 48 10 00',
        init_neon='02 84 00 4f e3 87 07 4f',
        body_neon='20 00 c0 3d 41 00 c0 3d 00 64 62 4e 21 64 62 4e 00 6c 63 4e 21 6c 63 4e 00 9c 61 4e 00 84 08 0f 00 00 00 fd',
        scalar_x64='44 0f bf 09 44 0f bf 12 45 31 db 45 85 c9 45 0f 4c cb 45 85 d2 45 0f 4c d3 41 bb ff 00 00 00 45 39 d9 45 0f 4f cb 45 39 da 45 0f 4f d3 45 0f af ca 41 c1 e9 08 44 88 08',
        scalar_neon='24 00 c0 79 45 00 c0 79 9f 00 00 71 84 c0 9f 1a bf 00 00 71 a5 c0 9f 1a e6 1f 80 52 9f 00 06 6b 84 d0 86 1a bf 00 06 6b a5 d0 86 1a 84 7c 05 1b 84 7c 08 53 04 00 00 39',
      }
      if arm then u32(0xf100007f);condition_branch(bad,11,0)
      else hex('4d 85 c0');condition_branch(bad,0,0x88) end
      if arm and profile=='neon' then
        local wide,rest=label(),label();mark(wide)
        u32(0xf100407f);condition_branch(rest,11,0)
        hex('20 04 40 ad 42 0c 40 ad 00 28 21 2e 20 28 21 6e 42 28 21 2e 62 28 21 6e 01 c0 22 2e 03 c0 22 6e 20 84 08 0f 60 84 08 4f 00 00 80 3d')
        u32(0x91004000);u32(0x91008021);u32(0x91008042);u32(0xd1004063)
        jump(wide);mark(rest)
      end
      if profile~='scalar' then
        hex(assert(snippets['init_'..profile]))
        if not arm and profile=='avx2' then

          local l32,d32=label(),label();mark(l32)
          hex('49 83 f8 20');condition_branch(d32,0,0x8c)
          hex('c5 fe 6f 01 c5 fe 6f 61 20 c5 fe 6f 0a c5 fe 6f 6a 20 c5 fd ee c2 c5 dd ee e2 c5 f5 ee ca c5 d5 ee ea c5 fd ea c3 c5 dd ea e3 c5 f5 ea cb c5 d5 ea eb c5 fd d5 c1 c5 dd d5 e5 c5 fd 71 d0 08 c5 dd 71 d4 08 c5 fd 67 c4 c4 e3 fd 00 c0 d8 c5 fe 7f 00 48 83 c0 20 48 83 c1 40 48 83 c2 40 49 83 e8 20')
          jump(l32);mark(d32)
        end
        mark(loop)
        if arm then u32(0xf100007f | (width<<10));condition_branch(tail,11,0)
        else hex('49 83 f8');bytes(string.char(width));condition_branch(tail,0,0x8c) end
        hex(assert(snippets['body_'..profile]))
        if arm then
          u32(0x91000000 | (width<<10));u32(0x91000021 | ((width*2)<<10));u32(0x91000042 | ((width*2)<<10));u32(0xd1000063 | (width<<10))
        else
          hex('48 83 c0');bytes(string.char(width));hex('48 83 c1');bytes(string.char(width*2));hex('48 83 c2');bytes(string.char(width*2));hex('49 83 e8');bytes(string.char(width))
        end
        jump(loop);mark(tail);if not arm and profile~='sse2' then hex('c5 f8 77') end
      end
      mark(scalar)
      if arm then u32(0xf100007f);condition_branch(done,13,0)
      else hex('4d 85 c0');condition_branch(done,0,0x8e) end
      hex(snippets['scalar_'..(arm and 'neon' or 'x64')])
      if arm then u32(0x91000400);u32(0x91000821);u32(0x91000842);u32(0xd1000463)
      else hex('48 ff c0 48 83 c1 02 48 83 c2 02 49 ff c8') end
      jump(scalar);mark(done);generate({'num',0});jump(exit);mark(bad);generate({'num',-1});mark(exit);return
    end
    if special=='kırp_i32_u8' or special=='kare_kırp_i16_u8' then
      local square=special=='kare_kırp_i16_u8';local kind=square and 'square' or 'clip'
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 4 or 9);pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local bad,loop,tail,scalar,done,exit=label(),label(),label(),label(),label(),label()
      if arm then
        u32(0xf100005f);condition_branch(bad,11,0)
        u32(0xf1007c7f);condition_branch(bad,8,0);u32(0xf103fc9f);condition_branch(bad,8,0)
      else
        hex('48 85 d2');condition_branch(bad,0,0x88)
        hex('49 83 f8 1f');condition_branch(bad,0,0x87);hex('49 81 f9 ff 00 00 00');condition_branch(bad,0,0x87)
      end
      local profile=instruction
      if square and profile=='avx512' then profile='avx2' elseif not square and profile=='avx512bw' then profile='avx512' end
      local width=(profile=='avx512' or profile=='avx512bw') and 16 or (profile=='avx2' and 8 or 4)
      local snippets={        clip_init_sse2='66 41 0f 6e e0 66 41 0f 6e e9 66 0f 70 ed 00',
        square_init_sse2='66 41 0f 6e e0 66 41 0f 6e d9 f2 0f 70 db 00 66 0f 70 db 00 41 ba ff 00 00 00 66 41 0f 6e ea 66 0f 70 ed 00',
        clip_sse2='f3 41 0f 6f 03 66 0f e2 c4 66 0f ef d2 66 0f 6f c8 66 0f 66 ca 66 0f db c1 66 0f 6f c8 66 0f 66 cd 66 0f 6f d1 66 0f db cd 66 0f df d0 66 0f eb d1 66 0f 6b d2 66 0f 67 d2 66 0f 7e 10',
        square_sse2='f3 41 0f 7e 03 66 0f ef d2 66 0f ee c2 66 0f ea c3 66 0f d5 c0 66 0f 61 c2 66 0f e2 c4 66 0f 6f c8 66 0f 66 cd 66 0f 6f d1 66 0f db cd 66 0f df d0 66 0f eb d1 66 0f 6b d2 66 0f 67 d2 66 0f 7e 10',
        clip_init_avx2='c4 c1 79 6e e0 c4 c1 79 6e e9 c4 e2 7d 58 ed',
        square_init_avx2='c4 c1 79 6e e0 c4 c1 79 6e d9 c4 e2 79 79 db 41 ba ff 00 00 00 c4 c1 79 6e ea c4 e2 7d 58 ed',
        clip_avx2='c4 c1 7e 6f 03 c5 fd e2 c4 c5 ed ef d2 c4 e2 7d 3d c2 c4 e2 7d 39 c5 c5 fd 6b c0 c4 e3 fd 00 c0 d8 c5 f9 67 c0 c5 f9 d6 00',
        square_avx2='c4 c1 7a 6f 03 c5 e9 ef d2 c5 f9 ee c2 c5 f9 ea c3 c5 f9 d5 c0 c4 e2 7d 33 c0 c5 fd e2 c4 c4 e2 7d 39 c5 c5 fd 6b c0 c4 e3 fd 00 c0 d8 c5 f9 67 c0 c5 f9 d6 00',
        clip_init_avx512='c4 c1 79 6e e0 c4 c1 79 6e e9 62 f2 7d 48 58 ed',
        square_init_avx512bw='c4 c1 79 6e e0 c4 c1 79 6e d9 c4 e2 7d 79 db 41 ba ff 00 00 00 c4 c1 79 6e ea 62 f2 7d 48 58 ed',
        clip_avx512='62 d1 7e 48 6f 03 62 f1 7d 48 e2 c4 62 f1 6d 48 ef d2 62 f2 7d 48 3d c2 62 f2 7d 48 39 c5 62 f2 7e 48 11 00',
        square_avx512bw='c4 c1 7e 6f 03 c5 ed ef d2 c5 fd ee c2 c5 fd ea c3 c5 fd d5 c0 62 f2 7d 48 33 c0 62 f1 7d 48 e2 c4 62 f2 7d 48 39 c5 62 f2 7e 48 11 00',
        clip_init_neon='e5 03 03 4b a4 0c 04 4e 85 0c 04 4e 02 04 00 4f',
        square_init_neon='e5 03 03 4b a4 0c 04 4e 83 0c 02 0e 02 04 00 4f e5 1f 80 52 a5 0c 04 4e',
        clip_neon='20 00 c0 3d 00 44 a4 4e 00 64 a2 4e 00 6c a5 4e 00 48 61 0e 00 28 21 2e 00 00 00 bd',
        square_neon='20 00 40 fd 00 64 62 0e 00 6c 63 0e 00 9c 60 0e 00 a4 10 2f 00 44 a4 4e 00 6c a5 4e 00 48 61 0e 00 28 21 2e 00 00 00 bd',
        clip_tail_neon='25 00 40 b9 a5 28 c3 1a bf 00 00 71 a5 a0 9f 1a bf 00 04 6b a5 d0 84 1a 05 00 00 39',
        square_tail_neon='25 00 c0 79 bf 00 00 71 a5 a0 9f 1a bf 00 04 6b a5 d0 84 1a a5 7c 05 1b a5 24 c3 1a e6 1f 80 52 bf 00 06 6b a5 d0 86 1a 05 00 00 39',
        clip_tail_x64='45 8b 13 41 d3 fa 45 31 c0 45 85 d2 45 0f 4c d0 45 39 ca 45 0f 4f d1 44 88 10',
        square_tail_x64='45 0f bf 13 45 31 c0 45 85 d2 45 0f 4c d0 45 39 ca 45 0f 4f d1 45 0f af d2 41 d3 ea 41 b8 ff 00 00 00 45 39 c2 45 0f 4f d0 44 88 10',
        clip_avx='c4 c1 7a 6f 03 c5 f9 e2 c4 c5 e9 ef d2 c5 f9 6f c8 c5 f1 66 ca c5 f9 db c1 c5 f9 6f c8 c5 f1 66 cd c5 f9 6f d1 c5 f1 db cd c5 e9 df d0 c5 e9 eb d1 c5 e9 6b d2 c5 e9 67 d2 c5 f9 7e 10',
        square_avx='c4 c1 7a 7e 03 c5 e9 ef d2 c5 f9 ee c2 c5 f9 ea c3 c5 f9 d5 c0 c5 f9 61 c2 c5 f9 e2 c4 c5 f9 6f c8 c5 f1 66 cd c5 f9 6f d1 c5 f1 db cd c5 e9 df d0 c5 e9 eb d1 c5 e9 6b d2 c5 e9 67 d2 c5 f9 7e 10',
        clip_init_avx='c4 c1 79 6e e0 c4 c1 79 6e e9 c5 f9 70 ed 00',
        square_init_avx='c4 c1 79 6e e0 c4 c1 79 6e d9 c5 fb 70 db 00 c5 f9 70 db 00 41 ba ff 00 00 00 c4 c1 79 6e ea c5 f9 70 ed 00'}
      if profile~='scalar' then hex(assert(snippets[kind..'_init_'..profile])) end
      if not arm then hex('49 89 cb 4c 89 c1') end
      if profile~='scalar' then
        mark(loop)
        if arm then u32(0xf100005f | (width<<10));condition_branch(tail,11,0)
        else hex('48 83 fa');bytes(string.char(width));condition_branch(tail,0,0x8c) end
        hex(assert(snippets[kind..'_'..profile]))
        if arm then u32(0x91000000 | (width<<10));u32(0x91000021 | ((width*(square and 2 or 4))<<10));u32(0xd1000042 | (width<<10))
        else hex('48 83 c0');bytes(string.char(width));hex('49 83 c3');bytes(string.char(width*(square and 2 or 4)));hex('48 83 ea');bytes(string.char(width)) end
        jump(loop);mark(tail);if not arm and profile~='sse2' then hex('c5 f8 77') end
      end
      mark(scalar)
      if arm then u32(0xf100005f);condition_branch(done,13,0)
      else hex('48 85 d2');condition_branch(done,0,0x8e) end
      hex(snippets[kind..'_tail_'..(arm and 'neon' or 'x64')])
      if arm then u32(0x91000400);u32(0x91000021 | ((square and 2 or 4)<<10));u32(0xd1000442)
      else hex('48 ff c0 49 83 c3');bytes(string.char(square and 2 or 4));hex('48 ff ca') end
      jump(scalar);mark(done);generate({'num',0});jump(exit);mark(bad);generate({'num',-1});mark(exit);return
    end
    if special=='nokta_u8_i8' or special=='katla_u8_i8_i32' then
      local dot=special=='nokta_u8_i8'
      if not e.yb_hazir then
        Y.args_push(e)
        if not dot then pop(arm and 3 or 8) end;pop(2);pop(1);pop(0)
      end

      local loop,tail,scalar,done,bad,exit=label(),label(),label(),label(),label(),label()
      if arm then
        if dot then u32(0xd2800003) end
        u32(0xf100005f);condition_branch(dot and done or bad,11,0)
        if not dot then u32(0xf103fc7f);condition_branch(bad,8,0) end
      else
        if dot then hex('49 89 c2 49 89 cb 45 31 c0') end
        hex('48 85 d2');condition_branch(dot and done or bad,0,0x88)
        if not dot then hex('49 81 f8 ff 00 00 00');condition_branch(bad,0,0x87) end
      end
      local profile=instruction
      if profile=='avx512bw' and not dot then profile='avx512' end
      if profile=='avx512' and dot then profile='avx2' end
      local width=dot and (profile=='avx512bw' and 32 or 16) or (profile=='avx512' and 16 or 8)
      if profile~='scalar' then
        local init={          sse2='66 41 0f 6e e0 f2 0f 70 e4 00 66 0f 70 e4 00',
          avx2='c4 c1 79 6e e0 c4 e2 7d 58 e4',
          avx512='c4 c1 79 6e e0 62 f2 7d 48 58 e4',
          neon='64 0c 02 4e',
          avx='c4 c1 79 6e e0 c5 fb 70 e4 00 c5 f9 70 e4 00'}
        if not dot then hex(assert(init[profile])) end
        mark(loop)
        if arm then u32(0xf100005f | (width<<10));condition_branch(tail,11,0)
        else hex('48 83 fa');bytes(string.char(width));condition_branch(tail,0,0x8c) end
        local body={          dot_sse2='f3 41 0f 6f 02 f3 41 0f 6f 0b 66 0f ef d2 66 0f 6f da 66 0f 64 d9 66 0f 6f e0 66 0f 60 c2 66 0f 68 e2 66 0f 6f e9 66 0f 60 cb 66 0f 68 eb 66 0f f5 c1 66 0f f5 e5 66 0f fe c4 66 0f 6f c8 66 0f 73 d9 08 66 0f fe c1 66 0f 6f c8 66 0f 73 d9 04 66 0f fe c1 66 0f 7e c0 48 98 49 01 c0',
          dot_avx2='c4 c2 7d 30 02 c4 c2 7d 20 0b c5 fd f5 c1 c4 e3 7d 39 c1 01 c5 f9 fe c1 c5 f1 73 d8 08 c5 f9 fe c1 c5 f1 73 d8 04 c5 f9 fe c1 c5 f9 7e c0 48 98 49 01 c0',
          dot_avx512bw='62 d2 7d 48 30 02 62 d2 7d 48 20 0b 62 f1 7d 48 f5 c1 62 f3 fd 48 3b c1 01 c5 fd fe c1 c4 e3 7d 39 c1 01 c5 f9 fe c1 c5 f1 73 d8 08 c5 f9 fe c1 c5 f1 73 d8 04 c5 f9 fe c1 c5 f9 7e c0 48 98 49 01 c0',
          dot_neon='00 00 c0 3d 21 00 c0 3d 02 a4 08 2f 03 a4 08 6f 24 a4 08 0f 25 a4 08 4f 40 c0 64 0e 40 80 64 4e 60 80 65 0e 60 80 65 4e 00 b8 b1 4e 04 2c 04 4e 63 00 04 8b',
          column_sse2='f3 0f 7e 01 66 0f ef d2 66 0f 64 d0 66 0f 60 c2 66 0f d5 c4 66 0f 6f d0 66 0f 71 e2 0f 66 0f 6f c8 66 0f 61 c2 66 0f 69 ca f3 0f 6f 10 f3 0f 6f 58 10 66 0f fe c2 66 0f fe cb f3 0f 7f 00 f3 0f 7f 48 10',
          column_avx2='c4 e2 7d 21 01 c4 e2 7d 40 c4 c5 fd fe 00 c5 fe 7f 00',
          column_avx512='62 f2 7d 48 21 01 62 f2 7d 48 40 c4 62 f1 7d 48 fe 00 62 f1 7e 48 7f 00',
          column_neon='20 00 40 fd 00 a4 08 0f 00 9c 64 4e 01 a4 10 0f 02 a4 10 4f 03 00 c0 3d 05 04 c0 3d 21 84 a3 4e 42 84 a5 4e 01 00 80 3d 02 04 80 3d',
          dot_avx='c4 c1 7a 6f 02 c4 c1 7a 6f 0b c5 e9 ef d2 c5 f9 6f da c5 e1 64 d9 c5 f9 6f e0 c5 f9 60 c2 c5 d9 68 e2 c5 f9 6f e9 c5 f1 60 cb c5 d1 68 eb c5 f9 f5 c1 c5 d9 f5 e5 c5 f9 fe c4 c5 f9 6f c8 c5 f1 73 d9 08 c5 f9 fe c1 c5 f9 6f c8 c5 f1 73 d9 04 c5 f9 fe c1 c5 f9 7e c0 48 98 49 01 c0',
          column_avx='c5 fa 7e 01 c5 e9 ef d2 c5 e9 64 d0 c5 f9 60 c2 c5 f9 d5 c4 c5 f9 6f d0 c5 e9 71 e2 0f c5 f9 6f c8 c5 f9 61 c2 c5 f1 69 ca c5 fa 6f 10 c5 fa 6f 58 10 c5 f9 fe c2 c5 f1 fe cb c5 fa 7f 00 c5 fa 7f 48 10'};hex(assert(body[(dot and 'dot_' or 'column_')..profile]))
        if arm then
          u32(0x91000000 | ((width*(dot and 1 or 4))<<10));u32(0x91000021 | (width<<10));u32(0xd1000042 | (width<<10))
        elseif dot then hex('49 83 c2');bytes(string.char(width));hex('49 83 c3');bytes(string.char(width));hex('48 83 ea');bytes(string.char(width))
        else hex('48 83 c0');bytes(string.char(width*4));hex('48 83 c1');bytes(string.char(width));hex('48 83 ea');bytes(string.char(width)) end
        jump(loop);mark(tail)
        if not arm and profile~='sse2' then hex('c5 f8 77') end
      end
      mark(scalar)
      if arm then
        u32(0xf100005f);condition_branch(done,13,0)
        if dot then u32(0x39400004);u32(0x39800025);u32(0x9b050c83)
        else u32(0x39c00024);u32(0x1b037c84);u32(0xb9400005);u32(0x0b0400a5);u32(0xb9000005) end
        u32(0x91000000 | ((dot and 1 or 4)<<10));u32(0x91000421);u32(0xd1000442)
      else
        hex('48 85 d2');condition_branch(done,0,0x8e)
        if dot then hex('49 0f b6 02 49 0f be 0b 48 0f af c1 49 01 c0 49 ff c2 49 ff c3')
        else hex('44 0f be 09 45 0f af c8 44 01 08 48 83 c0 04 48 ff c1') end
        hex('48 ff ca')
      end
      jump(scalar);mark(done)
      if dot then if arm then u32(0xaa0303e0) else hex('4c 89 c0') end
      else generate({'num',0}) end
      jump(exit);mark(bad);generate({'num',-1});mark(exit);return
    end
    if special=='bit_gör' then generate(e[3][2]);normalize(e.type);return end
    if special=='gör' or special=='dizi_gör' then generate(e[3][2]);return end
    if special=='boyut' then generate({'num',e.size});return end
    if special=='adres' or special=='adres_bitleri' then generate(e[3][1]);return end
    if special=='sil' then generate({'call','bellek_bırak',{e[3][1]}});return end
    if special=='yerel' then generate({'call','dizi',{{'num',e.size}}});return end
    if special=='yeni' then generate({'call','bellek_ayır',{{'num',e.size}}});return end
    if special=='yerel_dizi' then generate({'call','dizi',{{'num',e.size*e.count}}});return end
    if special=='yeni_dizi' then generate({'call','__t_array_alloc',{e[3][2],{'num',e.size}}});return end
    if numeric[special] then
      local from=e[3][1].type;local sf=(numeric[from] or {}).float;local df=numeric[special].float
      generate(e[3][1])
      if sf and df then
        if from~=special then
          fp_in(from,0,0)
          if arm then u32(special=='f32' and 0x1e624000 or 0x1e22c000)
          else hex(special=='f32' and 'f2 0f 5a c0' or 'f3 0f 5a c0') end
          fp_out(special)
        end
      elseif df then
        local unsigned=from=='u64'
        if arm then u32((special=='f32' and 0x9e220000 or 0x9e620000) | (unsigned and 0x10000 or 0))
        else
          local regular,done=label(),label()
          if unsigned then
            hex('48 85 c0');condition_branch(regular,0,0x89)
            hex('48 89 c1 48 83 e1 01 48 d1 e8 48 09 c8')
            hex(special=='f32' and 'f3 48 0f 2a c0 f3 0f 58 c0' or 'f2 48 0f 2a c0 f2 0f 58 c0');jump(done);mark(regular)
          end
          hex(special=='f32' and 'f3 48 0f 2a c0' or 'f2 48 0f 2a c0');mark(done)
        end
        fp_out(special)
      elseif sf then
        local unsigned=special=='u64';local invalid,done=label(),label()
        fp_in(from,0,0)
        generate({'real',unsigned and 18446744073709551616.0 or 9223372036854775808.0,type=from});fp_in(from,1,0);fp_compare(from)
        condition_branch(invalid,2,0x83)
        if not arm then condition_branch(invalid,0,0x8a) end
        generate({'real',unsigned and 0.0 or -9223372036854775808.0,type=from});fp_in(from,1,0);fp_compare(from)
        condition_branch(invalid,4,0x82)
        if arm then u32((from=='f32' and 0x9e380000 or 0x9e780000) | (unsigned and 0x10000 or 0))
        else
          local regular,converted=label(),label()
          if unsigned then
            generate({'real',9223372036854775808.0,type=from});fp_in(from,1,0);fp_compare(from);condition_branch(regular,0,0x82)
            hex(from=='f32' and 'f3 0f 5c c1 f3 48 0f 2c c0' or 'f2 0f 5c c1 f2 48 0f 2c c0')
            hex('48 0f ba f8 3f');jump(converted);mark(regular)
          end
          hex(from=='f32' and 'f3 48 0f 2c c0' or 'f2 48 0f 2c c0');mark(converted)
        end
        jump(done);mark(invalid);if arm then u32(0xd4200000) else hex('0f 0b') end;mark(done)
      end
      normalize(special);return
    end
    if special=='karekök' then
      generate(e[3][1]);fp_in(e.type,0,0)
      if arm then u32(e.type=='f32' and 0x1e21c000 or 0x1e61c000) else hex(e.type=='f32' and 'f3 0f 51 c0' or 'f2 0f 51 c0') end
      fp_out(e.type);return
    end
    if special=='işlev_adresi' then address(entries[e[3][1][2]]);return end
    if special=='adres_ekle' then
      if arm and optimization>0 then
        local c=H.leaf_constant(e[3][2])
        if c and c>-4096 and c<16777216 then
          local rb=H.leaf_register(e[3][1]);if not rb then generate(e[3][1]);rb=0 end
          if c==0 then move_register(0,rb)
          elseif c<0 then u32(0xd1000000 | ((-c)<<10) | (rb<<5))
          elseif c<4096 then u32(0x91000000 | (c<<10) | (rb<<5))
          else u32(0x91400000 | ((c>>12)<<10) | (rb<<5));if c%4096~=0 then u32(0x91000000 | ((c%4096)<<10)) end end
          return
        end
        H.emit_arm_binary({'+',e[3][1],e[3][2],type='i64',operand='i64'},0);return
      end
      memory_arguments(e[3],false)
      if arm then u32(0x8b010000) else hex('48 01 c8') end;return
    end
    if special=='işlemci_özellikleri' then
      if arm then generate({'call','__t_arm_features',{},type='u64'})
      else
        local done,no_bw=label(),label()
        hex('53 45 31 d2 31 c0 0f a2 41 89 c0 83 f8 01');condition_branch(done,0,0x82)
        hex('b8 01 00 00 00 0f a2 f7 c2 00 00 00 04');condition_branch(done,0,0x84)
        hex('41 ba 01 00 00 00')
        if Y.x64_popcnt then
          local no_popcnt=label()
          hex('f7 c1 00 00 80 00');condition_branch(no_popcnt,0,0x84)
          hex('41 81 ca 00 01 00 00');mark(no_popcnt)
        end
        hex('81 e1 00 00 00 1c 81 f9 00 00 00 1c');condition_branch(done,0,0x85)
        hex('31 c9 0f 01 d0 41 89 c3 83 e0 06 83 f8 06');condition_branch(done,0,0x85)
        hex('41 83 ca 02 41 83 f8 07');condition_branch(done,0,0x82)
        hex('b8 07 00 00 00 31 c9 0f a2')
        if Y.x64_bmi1 then
          local no_bmi1=label()
          hex('f7 c3 08 00 00 00');condition_branch(no_bmi1,0,0x84)
          hex('41 81 ca 00 04 00 00');mark(no_bmi1)
        end
        if Y.x64_bmi2 then
          local no_bmi2=label()
          hex('f7 c3 00 01 00 00');condition_branch(no_bmi2,0,0x84)
          hex('41 81 ca 00 08 00 00');mark(no_bmi2)
        end
        hex('f7 c3 20 00 00 00');condition_branch(done,0,0x84)
        hex('41 83 ca 04')
        if Y.avx_vnni then

          local no_avx_vnni,restore_leaf7=label(),label()
          hex('83 f8 01');condition_branch(no_avx_vnni,0,0x82)
          hex('53 51 b8 07 00 00 00 b9 01 00 00 00 0f a2 a9 10 00 00 00');condition_branch(restore_leaf7,0,0x84)
          hex('41 81 ca 00 10 00 00');mark(restore_leaf7);hex('59 5b');mark(no_avx_vnni)
        end
        hex('41 81 e3 e6 00 00 00 41 81 fb e6 00 00 00');condition_branch(done,0,0x85)
        hex('f7 c3 00 00 01 00');condition_branch(done,0,0x84)
        hex('41 83 ca 08 f7 c3 00 00 00 40');condition_branch(no_bw,0,0x84)
        hex('41 83 ca 10')

        local no_vbmi2=label()
        hex('f7 c3 00 00 00 80');condition_branch(no_vbmi2,0,0x84)
        hex('f7 c1 40 00 00 00');condition_branch(no_vbmi2,0,0x84)
        hex('41 81 ca 00 20 00 00');mark(no_vbmi2);mark(no_bw)
        hex('f7 c1 00 08 00 00');condition_branch(done,0,0x84)
        hex('41 81 ca 80 00 00 00');mark(done);hex('4c 89 d0 5b')
      end
      return
    end
    if special=='işlemci_bekle' then
      if arm then u32(0xd503203f);u32(0xd2800000) else hex('f3 90 31 c0') end;return
    end
    if special=='öngetir' then
      generate(e[3][1]);if arm then u32(0xf9800000);u32(0xd2800000) else hex('0f 18 08 31 c0') end;return
    end
    if special=='bayt_ters' or special=='son_bit' or special=='bit_ters' then
      generate(e[3][1])
      if special=='bit_ters' then
        if arm then u32(0xdac00000)
        else
          for _,v in ipairs({{1,0x5555555555555555},{2,0x3333333333333333},{4,0x0f0f0f0f0f0f0f0f}}) do
            hex('48 89 c1 48 c1 e9');bytes(string.char(v[1]));hex('48 ba');bytes(string.pack('<i8',v[2]))
            hex('48 21 d1 48 21 d0 48 c1 e0');bytes(string.char(v[1]));hex('48 09 c8')
          end
          hex('48 0f c8')
        end
      elseif special=='bayt_ters' then if arm then u32(0xdac00c00) else hex('48 0f c8') end
      elseif arm then
        u32(0xdac01000);u32(0xd28007e1);u32(0xcb000020)
      else hex('48 0f bd c8 48 c7 c0 ff ff ff ff 48 0f 45 c1') end
      return
    end
    if special=='atomik_oku' or special=='atomik_yaz' or special=='atomik_ekle' or special=='atomik_kıyas_değiştir' then
      Y.args_push(e)
      if #e[3]==3 then pop(2) end
      if #e[3]>=2 then pop(1) end;pop(0)
      if arm then
        if special=='atomik_oku' then u32(0xc8dffc00)
        elseif special=='atomik_yaz' then u32(0xc89ffc01);u32(0xaa0103e0)
        elseif special=='atomik_ekle' then
          for _,v in ipairs({0xc85ffc02,0x8b010043,0xc804fc03,0x35ffffa4,0xaa0203e0}) do u32(v) end
        else
          for _,v in ipairs({0xc85ffc03,0xeb01007f,0x54000061,0xc804fc02,0x35ffff84,0xd5033f5f,0xaa0303e0}) do u32(v) end
        end
      else
        if special=='atomik_oku' then hex('48 8b 00')
        elseif special=='atomik_yaz' then hex('48 89 08 48 89 c8')
        elseif special=='atomik_ekle' then hex('f0 48 0f c1 08 48 89 c8')
        else hex('49 89 c0 48 89 c8 f0 49 0f b1 10') end
      end
      return
    end
    if special=='çarp_yüksek_u64' then
      generate(e[3][1]);push();generate(e[3][2]);pop(1)
      if arm then u32(0x9bc17c00) else hex('48 f7 e1 48 89 d0') end;return
    end
    if special=='kırp_i16_u8' then
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local fail_label,done,scalar,loop=label(),label(),label(),label()

      if arm then
        u32(0xf103fc7f);patches[#patches+1]={#code,fail_label,'cond8'};u32(0x54000008)
      else
        hex('49 81 f8 ff 00 00 00 0f 87');patches[#patches+1]={#code,fail_label,'rel32'};u32(0)
      end
      local enc={arm_init='62 0c 02 4e 01 84 00 4f',arm_body='20 00 c0 3d 00 64 61 4e 00 6c 62 4e 00 28 21 2e 00 00 00 fd',arm_tail='24 00 c0 79 9f 00 00 71 84 a0 9f 1a 9f 00 03 6b 84 d0 83 1a 04 00 00 39',x64_init='66 41 0f 6e d0 f2 0f 70 d2 00 66 0f 70 d2 00 66 0f ef c9',x64_body='f3 0f 6f 01 66 0f ee c1 66 0f ea c2 66 0f 67 c1 66 0f d6 00',x64_tail='44 0f bf 09 45 31 d2 45 85 c9 45 0f 4c ca 45 39 c1 45 0f 4f c8 44 88 08'}
      local function less(n,l)
        if arm then u32(0xf100005f | (n<<10));patches[#patches+1]={#code,l,'cond11'};u32(0x5400000b)
        else hex('48 83 fa');bytes(string.char(n));hex('0f 8c');patches[#patches+1]={#code,l,'rel32'};u32(0) end
      end
      local function advance(n)
        if arm then u32(0x91000000 | (n<<10));u32(0x91000021 | ((n*2)<<10));u32(0xd1000042 | (n<<10))
        else
          hex('48 83 c0');bytes(string.char(n));hex('48 83 c1');bytes(string.char(n*2));hex('48 83 ea');bytes(string.char(n))
        end
      end
      if instruction~='scalar' then
        hex(enc[arm and 'arm_init' or 'x64_init'])
        mark(loop);less(8,scalar);hex(enc[arm and 'arm_body' or 'x64_body']);advance(8);jump(loop)
      end
      mark(scalar);less(1,done);hex(enc[arm and 'arm_tail' or 'x64_tail']);advance(1);jump(scalar)
      mark(fail_label);generate({'num',-1});local exit_label=label();jump(exit_label)
      mark(done);generate({'num',0});mark(exit_label);return
    end
    if special=='vektör_topla_i32' or special=='vektör_topla_i16' or special=='vektör_çıkar_i16' or special=='vektör_enbüyük_i16' then
      local word=special~='vektör_topla_i32';local subtract=special=='vektör_çıkar_i16';local maxop=special=='vektör_enbüyük_i16';local element=word and 2 or 4
      local profile=(word and instruction=='avx512') and 'avx2' or instruction
      if not word and profile=='avx512bw' then profile='avx512' end

      local nn=e[3][4] and e[3][4][1]=='num' and e[3][4][2]
      if not arm and nn and nn>=0 then
        if (profile=='avx512' or profile=='avx512bw') and (nn<64//element or (nn%(64//element)~=0 and nn%(32//element)==0)) then profile='avx2' end
        if profile=='avx2' and (nn<32//element or (nn%(32//element)~=0 and nn%(16//element)==0)) then profile='sse2' end
      end
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local scalar,loop,done=label(),label(),label()
      local width=profile=='scalar' and 1 or ((profile=='avx512' or profile=='avx512bw') and 64//element or (profile=='avx2' and 32//element or 16//element))
      local function less_than(n,l)
        if arm then
          u32(0xf100007f | (n<<10));patches[#patches+1]={#code,l,'cond11'};u32(0x5400000b)
        else
          hex('49 83 f8');bytes(string.char(n));hex('0f 8c');patches[#patches+1]={#code,l,'rel32'};u32(0)
        end
      end
      local function advance(n)
        if arm then
          for r=0,2 do u32(0x91000000 | ((n*element)<<10) | (r<<5) | r) end
          u32(0xd1000063 | (n<<10))
        else
          for _,h in ipairs({'48 83 c0','48 83 c1','48 83 c2'}) do hex(h);bytes(string.char(n*element)) end
          hex('49 83 e8');bytes(string.char(n))
        end
      end
      local n4=e[3][4];local sabit=n4[1]=='num' and n4[2] or (n4[1]=='var' and constants[n4[2]] and resolve_constant(n4[2]).value) or nil
      if arm and width>1 and sabit and sabit>0 and sabit%width==0 and sabit//width<=32 then

        local op=word and (maxop and 0x4e616400 or subtract and 0x6e618400 or 0x4e618400) or 0x4ea18400
        local steps=sabit//width;local i=0
        while i+1<steps do
          local p=(i//2)<<16
          u32(0xad400420 | p);u32(0xad400c42 | p)
          u32(op + 0x00010000);u32(op + 0x00020021)
          u32(0xad000400 | p)
          i=i+2
        end
        if i<steps then
          u32(0x3dc00020 | (i<<10));u32(0x3dc00041 | (i<<10));u32(op);u32(0x3d800000 | (i<<10))
        end
        u32(0xd2800000);return
      end
      if not arm and width>1 and sabit and sabit>0 and sabit%width==0 and sabit//width<=32 then

        local enc0={sse2='f3 0f 6f 01 f3 0f 6f 0a 66 0f fe c1 f3 0f 7f 00',avx='c5 fa 6f 01 c5 fa 6f 0a c5 f9 fe c1 c5 fa 7f 00',
          avx2='c5 fe 6f 01 c5 fe 6f 0a c5 fd fe c1 c5 fe 7f 00',avx512='62 f1 7e 48 6f 01 62 f1 7e 48 6f 0a 62 f1 7d 48 fe c1 62 f1 7e 48 7f 00'}
        local ops={add='fd',sub='f9',max='ee'}
        local function wenc(prof)
          local o=ops[maxop and 'max' or subtract and 'sub' or 'add']
          if prof=='sse2' then return 'f3 0f 6f 01 f3 0f 6f 0a 66 0f '..o..' c1 f3 0f 7f 00'
          elseif prof=='avx' then return 'c5 fa 6f 01 c5 fa 6f 0a c5 f9 '..o..' c1 c5 fa 7f 00'
          elseif prof=='avx2' then return 'c5 fe 6f 01 c5 fe 6f 0a c5 fd '..o..' c1 c5 fe 7f 00'
          else return '62 f1 ff 48 6f 01 62 f1 ff 48 6f 0a 62 f1 7d 48 '..o..' c1 62 f1 ff 48 7f 00' end
        end
        local tok={} for b in (word and wenc(profile) or enc0[profile]):gmatch('%S+') do tok[#tok+1]=b end
        local i=1; local L={} while tok[i]~='01' do L[#L+1]=tok[i]; i=i+1 end; i=i+1
        while tok[i]~='0a' do i=i+1 end; i=i+1
        local OP={} while tok[i]~='c1' do OP[#OP+1]=tok[i]; i=i+1 end; OP[#OP+1]='c1'; i=i+1
        local S={} while tok[i]~='00' do S[#S+1]=tok[i]; i=i+1 end
        local evex=(profile=='avx512' or profile=='avx512bw'); local vl=width*element
        local function mem(pre,reg,rm,o)
          hex(table.concat(pre,' '))
          if o==0 then bytes(string.char((reg<<3)|rm))
          elseif evex and o%vl==0 and o//vl<128 then bytes(string.char(0x40|(reg<<3)|rm)); bytes(string.char(o//vl))
          elseif not evex and o<128 then bytes(string.char(0x40|(reg<<3)|rm)); bytes(string.char(o))
          else bytes(string.char(0x80|(reg<<3)|rm)); bytes(string.pack('<i4',o)) end
        end
        for k=0,sabit//width-1 do
          local o=k*vl
          mem(L,0,1,o); mem(L,1,2,o); hex(table.concat(OP,' ')); mem(S,0,0,o)
        end
        if profile~='sse2' then hex('c5 f8 77') end
        hex('31 c0');return
      end
      if width>1 then
        if arm then

          local big=label();mark(big);less_than(width*4,loop)
          hex(word and (maxop and '20 20 40 4c 44 20 40 4c 00 64 64 4e 21 64 65 4e 42 64 66 4e 63 64 67 4e 00 20 00 4c' or subtract and '20 20 40 4c 44 20 40 4c 00 84 64 6e 21 84 65 6e 42 84 66 6e 63 84 67 6e 00 20 00 4c' or '20 20 40 4c 44 20 40 4c 00 84 64 4e 21 84 65 4e 42 84 66 4e 63 84 67 4e 00 20 00 4c') or '20 20 40 4c 44 20 40 4c 00 84 a4 4e 21 84 a5 4e 42 84 a6 4e 63 84 a7 4e 00 20 00 4c');advance(width*4);jump(big)
        end
        mark(loop);less_than(width,scalar)
        if arm then
          local op=word and (maxop and 0x4e616400 or subtract and 0x6e618400 or 0x4e618400) or 0x4ea18400
          for _,v in ipairs({0x3dc00020,0x3dc00041,op,0x3d800000}) do u32(v) end
        else
          local enc={
            sse2='f3 0f 6f 01 f3 0f 6f 0a 66 0f fe c1 f3 0f 7f 00',
            avx='c5 fa 6f 01 c5 fa 6f 0a c5 f9 fe c1 c5 fa 7f 00',
            avx2='c5 fe 6f 01 c5 fe 6f 0a c5 fd fe c1 c5 fe 7f 00',
            avx512='62 f1 7e 48 6f 01 62 f1 7e 48 6f 0a 62 f1 7d 48 fe c1 62 f1 7e 48 7f 00',
          }
          local words={
            add_sse2='f3 0f 6f 01 f3 0f 6f 0a 66 0f fd c1 f3 0f 7f 00',
            add_avx='c5 fa 6f 01 c5 fa 6f 0a c5 f9 fd c1 c5 fa 7f 00',
            add_avx2='c5 fe 6f 01 c5 fe 6f 0a c5 fd fd c1 c5 fe 7f 00',
            add_avx512bw='62 f1 ff 48 6f 01 62 f1 ff 48 6f 0a 62 f1 7d 48 fd c1 62 f1 ff 48 7f 00',
            sub_sse2='f3 0f 6f 01 f3 0f 6f 0a 66 0f f9 c1 f3 0f 7f 00',
            sub_avx='c5 fa 6f 01 c5 fa 6f 0a c5 f9 f9 c1 c5 fa 7f 00',
            sub_avx2='c5 fe 6f 01 c5 fe 6f 0a c5 fd f9 c1 c5 fe 7f 00',
            sub_avx512bw='62 f1 ff 48 6f 01 62 f1 ff 48 6f 0a 62 f1 7d 48 f9 c1 62 f1 ff 48 7f 00',
            max_sse2='f3 0f 6f 01 f3 0f 6f 0a 66 0f ee c1 f3 0f 7f 00',
            max_avx='c5 fa 6f 01 c5 fa 6f 0a c5 f9 ee c1 c5 fa 7f 00',
            max_avx2='c5 fe 6f 01 c5 fe 6f 0a c5 fd ee c1 c5 fe 7f 00',
            max_avx512bw='62 f1 ff 48 6f 01 62 f1 ff 48 6f 0a 62 f1 7d 48 ee c1 62 f1 ff 48 7f 00',
          };hex(assert(word and words[(maxop and 'max_' or subtract and 'sub_' or 'add_')..profile] or enc[profile]))
        end
        advance(width);jump(loop)
        if not arm and width>8//element then

          local ara,ara_bitti=label(),label();local w2=16//element
          mark(ara);less_than(w2,ara_bitti)
          local v=levels[profile]>=2
          if word then
            hex(v and 'c5 fa 6f 01 c5 fa 6f 0a' or 'f3 0f 6f 01 f3 0f 6f 0a')
            hex(v and (maxop and 'c5 f9 ee c1' or subtract and 'c5 f9 f9 c1' or 'c5 f9 fd c1') or (maxop and '66 0f ee c1' or subtract and '66 0f f9 c1' or '66 0f fd c1'))
            hex(v and 'c5 fa 7f 00' or 'f3 0f 7f 00')
          else
            hex(v and 'c5 fa 6f 01 c5 fa 6f 0a c5 f9 fe c1 c5 fa 7f 00' or 'f3 0f 6f 01 f3 0f 6f 0a 66 0f fe c1 f3 0f 7f 00')
          end
          advance(w2);jump(ara);mark(ara_bitti)
        end
      end
      mark(scalar);less_than(1,done)
      if arm and maxop then

        u32(0x79c00024);u32(0x79c00045);u32(0x6b05009f);u32(0x1a85c084);u32(0x79000004)
      elseif arm then
        u32(word and 0x79400024 or 0xb9400024);u32(word and 0x79400045 or 0xb9400045)
        u32(subtract and 0x4b050084 or 0x0b050084);u32(word and 0x79000004 or 0xb9000004)
      elseif maxop then
        hex('44 0f bf 09 44 0f bf 12 45 39 d1 45 0f 4c ca 66 44 89 08')
      elseif word then
        hex('44 0f b7 09 44 0f b7 12');hex(subtract and '45 29 d1' or '45 01 d1');hex('66 44 89 08')
      else hex('44 8b 09 44 03 0a 44 89 08') end
      advance(1);jump(scalar);mark(done)
      if not arm and levels[instruction]>=2 then hex('c5 f8 77') end
      if arm then u32(0xd2800000) else hex('31 c0') end;return
    end
    if special=='taşlar_havuz_i16' then

      local hizli=arm and instruction=='neon' or (not arm and (instruction=='avx2' or instruction=='avx512' or instruction=='avx512bw'))
      if not hizli then generate({'call','__t_taşlar_havuz_i16_düz',e[3],type='i64'});return end
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 4 or 9);pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local tas,satir,relu,bitti=label(),label(),label(),label()
      if arm then

        for r=16,28 do u32(0x6e201c00 + r*0x10021) end
        mark(tas);u32(0xf100005f);patches[#patches+1]={#code,bitti,'cond0'};u32(0x54000000)
        for _,v in ipairs({0x38401429,0xf8408406,0x4c4024c0,0xf1000529}) do u32(v) end
        mark(satir);u32(0xf100013f);patches[#patches+1]={#code,relu,'cond0'};u32(0x54000000)
        for _,v in ipairs({0xf8408406,0x4c4024c4,0x4e648400,0x4e658421,0x4e668442,0x4e678463,0xf1000529}) do u32(v) end
        jump(satir);mark(relu)
        for _,v in ipairs({0x4e7c6400,0x4e7c6421,0x4e7c6442,0x4e7c6463,
                           0x0e601210,0x4e601231,0x0e611252,0x4e611273,0x0e621294,0x4e6212b5,0x0e6312d6,0x4e6312f7,
                           0x4e606718,0x4e616739,0x4e62675a,0x4e63677b,0xf1000442}) do u32(v) end
        jump(tas);mark(bitti)
        for _,v in ipairs({0x4c9f2870,0x4c002874,0x4c002498,0xd2800000}) do u32(v) end;return
      end

      if windows then
        hex('48 83 ec 60 c5 fa 7f 34 24 c5 fa 7f 7c 24 10 c5 7a 7f 44 24 20 c5 7a 7f 4c 24 30 c5 7a 7f 54 24 40 c5 7a 7f 5c 24 50')
      end
      hex('49 89 c2')
      hex('c5 e5 ef db c5 cd ef f6 c5 c5 ef ff c4 41 3d ef c0 c4 41 35 ef c9 c4 41 2d ef d2 c4 41 25 ef db')
      mark(tas);hex('48 85 d2');hex('0f 84');patches[#patches+1]={#code,bitti,'rel32'};u32(0)
      hex('44 0f b6 19 48 ff c1')
      hex('49 8b 02 49 83 c2 08 c5 fe 6f 00 c5 fe 6f 48 20 49 ff cb')
      mark(satir);hex('4d 85 db');hex('0f 84');patches[#patches+1]={#code,relu,'rel32'};u32(0)
      hex('49 8b 02 49 83 c2 08 c5 fd fd 00 c5 f5 fd 48 20 49 ff cb');jump(satir)
      mark(relu);hex('c5 fd ee c3 c5 f5 ee cb')
      hex('c4 e2 7d 23 d0 c5 cd fe f2 c4 e3 7d 39 c2 01 c4 e2 7d 23 d2 c5 c5 fe fa')
      hex('c4 e2 7d 23 d1 c4 61 3d fe c2 c4 e3 7d 39 ca 01 c4 e2 7d 23 d2 c4 61 35 fe ca')
      hex('c4 61 2d ee d0 c4 61 25 ee d9 48 ff ca');jump(tas)
      mark(bitti);hex('c4 c1 7e 7f 30 c4 c1 7e 7f 78 20 c4 41 7e 7f 40 40 c4 41 7e 7f 48 60 c4 41 7e 7f 11 c4 41 7e 7f 59 20')
      hex('c5 f8 77')
      if windows then
        hex('c5 fa 6f 34 24 c5 fa 6f 7c 24 10 c5 7a 6f 44 24 20 c5 7a 6f 4c 24 30 c5 7a 6f 54 24 40 c5 7a 6f 5c 24 50 48 83 c4 60')
      end
      hex('31 c0');return
    end
    if special=='taş_havuz_i16' then

      if instruction=='scalar' then generate({'call','__t_taş_havuz_i16_düz',e[3],type='i64'});return end
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local dongu,bitti=label(),label()
      if arm then

        for _,v in ipairs({0x6e3c1f9c,0x4cdf2850,0x4c402854,0x4c402478,0xf8408404,0x4c402480,0xd1000421}) do u32(v) end
        mark(dongu);u32(0xf100003f);patches[#patches+1]={#code,bitti,'cond0'};u32(0x54000000)
        for _,v in ipairs({0xf8408404,0x4c402484,0x4e648400,0x4e658421,0x4e668442,0x4e678463,0xd1000421}) do u32(v) end
        jump(dongu);mark(bitti)
        for _,v in ipairs({0x4e7c6400,0x4e7c6421,0x4e7c6442,0x4e7c6463,
                           0x0e601210,0x4e601231,0x0e611252,0x4e611273,0x0e621294,0x4e6212b5,0x0e6312d6,0x4e6312f7,
                           0x4e606718,0x4e616739,0x4e62675a,0x4e63677b,
                           0x4c002854,0xd1010042,0x4c002850,0x4c002478,0xd2800000}) do u32(v) end
        return
      end

      if instruction=='avx512bw' then

        hex('4c 8b 10 48 83 c0 08 62 d1 fe 48 6f 02 48 ff c9')
        mark(dongu);hex('48 85 c9');hex('0f 84');patches[#patches+1]={#code,bitti,'rel32'};u32(0)
        hex('4c 8b 10 48 83 c0 08 62 d1 7d 48 fd 02 48 ff c9');jump(dongu);mark(bitti)
        hex('62 f1 f5 48 ef c9 62 f1 7d 48 ee c1')
        hex('62 f2 7d 48 23 c8 62 f1 75 48 fe 0a 62 f1 7e 48 7f 0a')
        hex('62 f3 fd 48 3b c1 01 62 f2 7d 48 23 c9 62 f1 75 48 fe 4a 01 62 f1 7e 48 7f 4a 01')
        hex('62 d1 7d 48 ee 00 62 d1 fe 48 7f 00 c5 f8 77 31 c0');return
      end
      if instruction=='avx2' or instruction=='avx512' then

        hex('4c 8b 10 48 83 c0 08 c4 c1 7e 6f 02 c4 c1 7e 6f 4a 20 48 ff c9')
        mark(dongu);hex('48 85 c9');hex('0f 84');patches[#patches+1]={#code,bitti,'rel32'};u32(0)
        hex('4c 8b 10 48 83 c0 08 c4 c1 7d fd 02 c4 c1 75 fd 4a 20 48 ff c9');jump(dongu);mark(bitti)
        hex('c5 ed ef d2 c5 fd ee c2 c5 f5 ee ca')
        hex('c4 e2 7d 23 d0 c5 ed fe 12 c5 fe 7f 12 c4 e3 7d 39 c2 01 c4 e2 7d 23 d2 c5 ed fe 52 20 c5 fe 7f 52 20')
        hex('c4 e2 7d 23 d1 c5 ed fe 52 40 c5 fe 7f 52 40 c4 e3 7d 39 ca 01 c4 e2 7d 23 d2 c5 ed fe 52 60 c5 fe 7f 52 60')
        hex('c4 c1 7d ee 00 c4 c1 7e 7f 00 c4 c1 75 ee 48 20 c4 c1 7e 7f 48 20 c5 f8 77 31 c0');return
      end

      local vex=levels[instruction]>=2
      hex('4c 8b 10 48 83 c0 08')
      hex(vex and 'c4 c1 7a 6f 02 c4 c1 7a 6f 4a 10 c4 c1 7a 6f 52 20 c4 c1 7a 6f 5a 30' or 'f3 41 0f 6f 02 f3 41 0f 6f 4a 10 f3 41 0f 6f 52 20 f3 41 0f 6f 5a 30')
      hex('48 ff c9');mark(dongu);hex('48 85 c9');hex('0f 84');patches[#patches+1]={#code,bitti,'rel32'};u32(0)
      hex('4c 8b 10 48 83 c0 08')
      hex(vex and 'c4 c1 79 fd 02 c4 c1 71 fd 4a 10 c4 c1 69 fd 52 20 c4 c1 61 fd 5a 30' or '66 41 0f fd 02 66 41 0f fd 4a 10 66 41 0f fd 52 20 66 41 0f fd 5a 30')
      hex('48 ff c9');jump(dongu);mark(bitti)
      hex(vex and 'c5 d1 ef ed c5 f9 ee c5 c5 f1 ee cd c5 e9 ee d5 c5 e1 ee dd' or '66 0f ef ed 66 0f ee c5 66 0f ee cd 66 0f ee d5 66 0f ee dd')
      for k=0,3 do
        local d0,d1,dm=string.format('%02x',32*k),string.format('%02x',32*k+16),string.format('%02x',16*k)
        if vex then
          hex('c4 e2 79 23 '..string.format('%02x',0xe0+k)..' c5 fa 6f 6a '..d0..' c5 d9 fe e5 c5 fa 7f 62 '..d0)
          hex('c5 f9 70 '..string.format('%02x',0xe0+k)..' ee c4 e2 79 23 e4 c5 fa 6f 6a '..d1..' c5 d9 fe e5 c5 fa 7f 62 '..d1)
          hex('c4 c1 7a 6f 60 '..dm..' c5 d9 ee '..string.format('%02x',0xe0+k)..' c4 c1 7a 7f 60 '..dm)
        else
          hex('66 0f 6f '..string.format('%02x',0xe0+k)..' 66 0f 61 e4 66 0f 72 e4 10 f3 0f 6f 6a '..d0..' 66 0f fe e5 f3 0f 7f 62 '..d0)
          hex('66 0f 6f '..string.format('%02x',0xe0+k)..' 66 0f 69 e4 66 0f 72 e4 10 f3 0f 6f 6a '..d1..' 66 0f fe e5 f3 0f 7f 62 '..d1)
          hex('f3 41 0f 6f 60 '..dm..' 66 0f ee '..string.format('%02x',0xe0+k)..' f3 41 0f 7f 60 '..dm)
        end
      end
      hex('31 c0');return
    end
    if special=='havuz_i16' then

      if instruction=='scalar' then generate({'call','__t_havuz_i16_düz',e[3],type='i64'});return end
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local dongu,bitti=label(),label()
      if arm then
        u32(0x6e231c63)
        mark(dongu);u32(0xf100207f);patches[#patches+1]={#code,bitti,'cond11'};u32(0x5400000b)
        for _,v in ipairs({0x3dc00000,0x4e636400,0x3d800000,
                           0x3dc00021,0x3dc00422,0x0e601021,0x4e601042,0x3d800021,0x3d800422,
                           0x3dc00044,0x4e606484,0x3d800044,
                           0x91004000,0x91008021,0x91004042,0xf1002063}) do u32(v) end
        jump(dongu);mark(bitti);u32(0xd2800000);return
      end
      local vex=levels[instruction]>=2
      hex(vex and 'c5 e1 ef db' or '66 0f ef db')
      mark(dongu);hex('49 83 f8 08');hex('0f 8c');patches[#patches+1]={#code,bitti,'rel32'};u32(0)
      if vex then
        hex('c5 fa 6f 00 c5 f9 ee c3 c5 fa 7f 00 c5 fa 6f 09 c5 fa 6f 51 10 c4 e2 79 23 e0 c5 f1 fe cc c5 f9 70 e0 ee c4 e2 79 23 e4 c5 e9 fe d4 c5 fa 7f 09 c5 fa 7f 51 10 c5 fa 6f 22 c5 d9 ee e0 c5 fa 7f 22')
      else
        hex('f3 0f 6f 00 66 0f ee c3 f3 0f 7f 00 f3 0f 6f 09 f3 0f 6f 51 10 66 0f 6f e0 66 0f 61 e4 66 0f 72 e4 10 66 0f fe cc 66 0f 6f e0 66 0f 69 e4 66 0f 72 e4 10 66 0f fe d4 f3 0f 7f 09 f3 0f 7f 51 10 f3 0f 6f 22 66 0f ee e0 f3 0f 7f 22')
      end
      hex('48 83 c0 10 48 83 c1 20 48 83 c2 10 49 83 e8 08');jump(dongu)
      mark(bitti);hex('31 c0');return
    end
    if special=='ekle_relu512_i32_i16' then

      if instruction=='scalar' then generate({'call','__t_ekle_relu512_i32_i16_düz',e[3],type='i64'});return end
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local dongu,bitti=label(),label()
      if arm then
        u32(0x4f000404)
        mark(dongu);u32(0xf100207f);patches[#patches+1]={#code,bitti,'cond11'};u32(0x5400000b)
        for _,v in ipairs({0x4cdfa820,0x4cdfa842,0x4ea28400,0x4ea38421,
          0x4ea46400,0x4ea46421,0x4f370400,0x4f370421,0x0e612802,
          0x4e612822,0x3c810402,0xd1002063}) do u32(v) end
        jump(dongu);mark(bitti);u32(0xd2800000);return
      end
      if levels[instruction]>=3 then
        hex('c5 d9 ef e4');mark(dongu);hex('49 83 f8 08');hex('0f 8c');patches[#patches+1]={#code,bitti,'rel32'};u32(0)
        hex('c5 fe 6f 01 c5 fd fe 02 c4 e2 7d 3d c4 c5 fd 72 e0 09 c4 e3 7d 39 c1 01 c5 f9 72 f0 10 c5 f9 72 e0 10 c5 f1 72 f1 10 c5 f1 72 e1 10 c5 f9 6b c1 c5 fa 7f 00 48 83 c1 20 48 83 c2 20 48 83 c0 10 49 83 e8 08')
        jump(dongu);mark(bitti);hex('c5 f8 77 31 c0');return
      end
      hex('66 0f ef e4');mark(dongu);hex('49 83 f8 08');hex('0f 8c');patches[#patches+1]={#code,bitti,'rel32'};u32(0)
      hex('f3 0f 6f 01 f3 0f 6f 49 10 66 0f fe 02 66 0f fe 4a 10 66 0f 6f d0 66 0f 6f d9 66 0f 72 e2 1f 66 0f 72 e3 1f 66 0f df d0 66 0f df d9 66 0f 72 e2 09 66 0f 72 e3 09 66 0f 72 f2 10 66 0f 72 f3 10 66 0f 72 e2 10 66 0f 72 e3 10 66 0f 6b d3 f3 0f 7f 10 48 83 c1 20 48 83 c2 20 48 83 c0 10 49 83 e8 08')
      jump(dongu);mark(bitti);hex('31 c0');return
    end
    if special=='yoğun_i16' then

      if instruction=='scalar' then generate({'call','__t_yoğun_i16_düz',e[3],type='i64'});return end
      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 4 or 9);pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local satir,ic,bitti=label(),label(),label()
      if arm then
        mark(satir);u32(0xf100009f);patches[#patches+1]={#code,bitti,'cond0'};u32(0x54000000)

        for _,v in ipairs({0x6e221c42,0x6e231c63,0x6e241c84,0x6e251ca5,0xaa0103e5,0xaa0303e6}) do u32(v) end
        local kuyruk,son=label(),label()
        mark(ic);u32(0xf10040df);patches[#patches+1]={#code,kuyruk,'cond11'};u32(0x5400000b)
        for _,v in ipairs({0x3cc104a0,0x3cc10441,0x3cc104a6,0x3cc10447,0x0e618002,0x4e618003,0x0e6780c4,0x4e6780c5,0xd10040c6}) do u32(v) end
        jump(ic)
        mark(kuyruk);u32(0xf10020df);patches[#patches+1]={#code,son,'cond11'};u32(0x5400000b)
        for _,v in ipairs({0x3cc104a0,0x3cc10441,0x0e618002,0x4e618003,0xd10020c6}) do u32(v) end
        jump(kuyruk)
        mark(son);for _,v in ipairs({0x4ea38442,0x4ea58484,0x4ea48442,0x4eb1b842,0xbc004402,0xd1000484}) do u32(v) end
        jump(satir)
        mark(bitti);u32(0xd2800000);return
      end
      local vex=levels[instruction]>=2
      mark(satir);hex('4d 85 c9');hex('0f 84');patches[#patches+1]={#code,bitti,'rel32'};u32(0)
      if instruction=='avx512bw' or instruction=='avx2' or instruction=='avx512' then
        local z=instruction=='avx512bw'

        local k32,k16,k8,son=label(),label(),label(),label()
        mark(satir);hex('4d 85 c9');hex('0f 84');patches[#patches+1]={#code,bitti,'rel32'};u32(0)
        hex(z and '62 f1 ed 48 ef d2 62 f1 e5 48 ef db' or 'c5 ed ef d2 c5 e5 ef db');hex('c5 dd ef e4 c5 d1 ef ed 49 89 ca 4d 89 c3')
        if z then
          mark(k32);hex('49 83 fb 40');hex('0f 8c');patches[#patches+1]={#code,k16,'rel32'};u32(0)
          hex('62 d1 fe 48 6f 02 62 f1 7d 48 f5 02 62 f1 6d 48 fe d0 62 d1 fe 48 6f 4a 01 62 f1 75 48 f5 4a 01 62 f1 65 48 fe d9')
          hex('49 81 c2 80 00 00 00 48 81 c2 80 00 00 00 49 83 eb 40');jump(k32)
          mark(k16);hex('49 83 fb 20');hex('0f 8c');patches[#patches+1]={#code,k8,'rel32'};u32(0)
          hex('62 d1 fe 48 6f 02 62 f1 7d 48 f5 02 62 f1 6d 48 fe d0 49 83 c2 40 48 83 c2 40 49 83 eb 20');jump(k16)
        else
          mark(k32);hex('49 83 fb 20');hex('0f 8c');patches[#patches+1]={#code,k16,'rel32'};u32(0)
          hex('c4 c1 7e 6f 02 c5 fd f5 02 c5 ed fe d0 c4 c1 7e 6f 4a 20 c5 f5 f5 4a 20 c5 e5 fe d9 49 83 c2 40 48 83 c2 40 49 83 eb 20');jump(k32)
          mark(k16);hex('49 83 fb 10');hex('0f 8c');patches[#patches+1]={#code,k8,'rel32'};u32(0)
          hex('c4 c1 7e 6f 02 c5 fd f5 02 c5 ed fe d0 49 83 c2 20 48 83 c2 20 49 83 eb 10');jump(k16)
        end

        if z then
          mark(k8);hex('49 83 fb 10');hex('0f 8c');patches[#patches+1]={#code,son,'rel32'};u32(0)
          hex('c4 c1 7e 6f 02 c5 fd f5 02 c5 dd fe e0 49 83 c2 20 48 83 c2 20 49 83 eb 10');jump(k8)
          mark(son);local s8,fin=label(),label()
          mark(s8);hex('49 83 fb 08');hex('0f 8c');patches[#patches+1]={#code,fin,'rel32'};u32(0)
          hex('c4 c1 7a 6f 02 c5 f9 f5 02 c5 d1 fe e8 49 83 c2 10 48 83 c2 10 49 83 eb 08');jump(s8)
          mark(fin);hex('62 f1 6d 48 fe d3 62 f1 6d 48 fe d4 62 f1 6d 48 fe d5 62 f3 fd 48 3b d0 01 c5 ed fe d0')
        else
          mark(k8);hex('49 83 fb 08');hex('0f 8c');patches[#patches+1]={#code,son,'rel32'};u32(0)
          hex('c4 c1 7a 6f 02 c5 f9 f5 02 c5 d9 fe e0 49 83 c2 10 48 83 c2 10 49 83 eb 08');jump(k8)
          mark(son);hex('c5 ed fe d3 c5 ed fe d4')
        end
        hex('c4 e3 7d 39 d0 01 c5 e9 fe d0 c5 f9 70 c2 4e c5 e9 fe d0 c5 f9 70 c2 b1 c5 e9 fe d0 c5 f9 7e 10 48 83 c0 04 49 ff c9');jump(satir)
        mark(bitti);hex('c5 f8 77 31 c0');return
      end

      hex(vex and 'c5 e9 ef d2 c5 e1 ef db' or '66 0f ef d2 66 0f ef db');hex('49 89 ca 4d 89 c3')
      local kuyruk,son=label(),label()
      mark(ic);hex('49 83 fb 10');hex('0f 8c');patches[#patches+1]={#code,kuyruk,'rel32'};u32(0)
      hex(vex and 'c4 c1 7a 6f 02 c5 fa 6f 0a c5 f9 f5 c1 c5 e9 fe d0 c4 c1 7a 6f 42 10 c5 fa 6f 4a 10 c5 f9 f5 c1 c5 e1 fe d8' or 'f3 41 0f 6f 02 f3 0f 6f 0a 66 0f f5 c1 66 0f fe d0 f3 41 0f 6f 42 10 f3 0f 6f 4a 10 66 0f f5 c1 66 0f fe d8')
      hex('49 83 c2 20 48 83 c2 20 49 83 eb 10');jump(ic)
      mark(kuyruk);hex('49 83 fb 08');hex('0f 8c');patches[#patches+1]={#code,son,'rel32'};u32(0)
      hex(vex and 'c4 c1 7a 6f 02 c5 fa 6f 0a c5 f9 f5 c1 c5 e9 fe d0' or 'f3 41 0f 6f 02 f3 0f 6f 0a 66 0f f5 c1 66 0f fe d0')
      hex('49 83 c2 10 48 83 c2 10 49 83 eb 08');jump(kuyruk)
      mark(son);hex(vex and 'c5 e9 fe d3 c5 f9 70 c2 4e c5 e9 fe d0 c5 f9 70 c2 b1 c5 e9 fe d0 c5 f9 7e 10' or '66 0f fe d3 66 0f 70 c2 4e 66 0f fe d0 66 0f 70 c2 b1 66 0f fe d0 66 0f 7e 10')
      hex('48 83 c0 04 49 ff c9');jump(satir)
      mark(bitti);hex('31 c0');return
    end
    if special=='vektör_topla_i8_i16' or special=='vektör_çıkar_i8_i16' then

      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local sub=special=='vektör_çıkar_i8_i16'
      local profile=(instruction=='avx512' or instruction=='avx512bw') and 'avx2' or instruction
      local scalar,loop,done,bad,exit=label(),label(),label(),label(),label()
      local width=profile=='scalar' and 1 or (profile=='avx2' and 16 or 8)
      local function less(n,l)
        if arm then u32(0xf100007f | (n<<10));condition_branch(l,11,0)
        else hex('49 83 f8');bytes(string.char(n));condition_branch(l,0,0x8c) end
      end
      local function advance(n)
        if arm then
          u32(0x91000000 | ((n*2)<<10));u32(0x91000021 | ((n*2)<<10))
          u32(0x91000042 | (n<<10));u32(0xd1000063 | (n<<10))
        else
          hex('48 83 c0');bytes(string.char(n*2));hex('48 83 c1');bytes(string.char(n*2))
          hex('48 83 c2');bytes(string.char(n));hex('49 83 e8');bytes(string.char(n))
        end
      end
      less(0,bad)
      if width>1 then
        if arm then
          local big=label();mark(big);less(32,loop)
          hex('20 20 40 4c')
          u32(0x3dc00044);u32(0x3dc00445)
          for _,v in ipairs({0x0e241000,0x4e241021,0x0e251042,0x4e251063}) do u32(v | (sub and 0x2000 or 0)) end
          hex('00 20 00 4c');advance(32);jump(big)
        end
        mark(loop);less(width,scalar)
        if arm then
          u32(0x3dc00020);u32(0xfd400041);u32(sub and 0x0e213000 or 0x0e211000);u32(0x3d800000)
        else
          local op=sub and 'f9' or 'fd'
          local enc={
            sse2='f3 0f 6f 01 f3 0f 7e 0a 66 0f 60 c9 66 0f 71 e1 08 66 0f '..op..' c1 f3 0f 7f 00',
            avx='c5 fa 6f 01 c4 e2 79 20 0a c5 f9 '..op..' c1 c5 fa 7f 00',
            avx2='c5 fe 6f 01 c4 e2 7d 20 0a c5 fd '..op..' c1 c5 fe 7f 00'}
          hex(assert(enc[profile]))
        end
        advance(width);jump(loop)
      end
      mark(scalar);less(1,done)
      if arm then
        u32(0x79c00024);u32(0x39c00045);u32(sub and 0x4b050084 or 0x0b050084);u32(0x79000004)
      else hex('44 0f bf 09 44 0f be 12');hex(sub and '45 29 d1' or '45 01 d1');hex('66 44 89 08') end
      advance(1);jump(scalar)
      mark(done);if arm then u32(0xd2800000) else hex('31 c0') end;jump(exit)
      mark(bad);if arm then u32(0x92800000) else hex('48 c7 c0 ff ff ff ff') end
      mark(exit);if not arm and levels[instruction]>=2 then hex('c5 f8 77') end;return
    end
    if special=='vektör_topla_i16_i32' then

      if not e.yb_hazir then
        Y.args_push(e)
        pop(arm and 3 or 8);pop(2);pop(1);pop(0)
      end
      local profile=instruction
      if not arm and (profile=='avx512' or profile=='avx512bw') then profile='avx2' end
      local fixed=e[3][4] and e[3][4][1]=='num' and e[3][4][2]
      local width=profile=='scalar' and 1 or (profile=='avx2' and 8 or 4)
      if not arm and fixed and fixed>=0 and fixed<=32 and width>1 and fixed%width==0 then

        local function mem(prefix,base,off)
          hex(prefix); bytes(string.char(base|(off~=0 and 0x40 or 0)))
          if off~=0 then bytes(string.char(off)) end
        end
        for j=0,fixed-width,width do
          if profile=='avx2' then
            mem('c5 fe 6f',1,j*4); mem('c4 e2 7d 23',10,j*2)
            hex('c5 fd fe c1'); mem('c5 fe 7f',0,j*4)
          elseif profile=='avx' then
            mem('c5 fa 6f',1,j*4); mem('c5 fa 7e',10,j*2)
            hex('c4 e2 79 23 c9 c5 f9 fe c1'); mem('c5 fa 7f',0,j*4)
          else
            mem('f3 0f 6f',1,j*4); mem('f3 0f 7e',10,j*2)
            hex('66 0f 61 c9 66 0f 72 e1 10 66 0f fe c1'); mem('f3 0f 7f',0,j*4)
          end
        end
        if profile=='avx' or profile=='avx2' then hex('c5 f8 77') end
        hex('31 c0')
        return
      end
      if arm and fixed and fixed>0 and fixed<=32 and fixed%4==0 and profile~='scalar' then

        for j=0,fixed//4-1 do
          u32(0x3dc00020|(j<<10));u32(0xfd400041|(j<<10));u32(0x0e611000);u32(0x3d800000|(j<<10))
        end
        u32(0xd2800000)
        return
      end
      local scalar,loop,done=label(),label(),label()
      local function less_than(n,l)
        if arm then u32(0xf100007f | (n<<10));patches[#patches+1]={#code,l,'cond11'};u32(0x5400000b)
        else hex('49 83 f8');bytes(string.char(n));hex('0f 8c');patches[#patches+1]={#code,l,'rel32'};u32(0) end
      end
      local function advance(n)
        if arm then u32(0x91000000 | ((n*4)<<10));u32(0x91000021 | ((n*4)<<10));u32(0x91000042 | ((n*2)<<10));u32(0xd1000063 | (n<<10))
        else hex('48 83 c0');bytes(string.char(n*4));hex('48 83 c1');bytes(string.char(n*4));hex('48 83 c2');bytes(string.char(n*2));hex('49 83 e8');bytes(string.char(n)) end
      end
      if width>1 then
        mark(loop);less_than(width,scalar)
        if arm then

          for _,v in ipairs({0x3dc00020,0xfd400041,0x0e611000,0x3d800000}) do u32(v) end
        else
          local enc={sse2='f3 0f 6f 01 f3 0f 7e 0a 66 0f 61 c9 66 0f 72 e1 10 66 0f fe c1 f3 0f 7f 00',
            avx='c5 fa 6f 01 c5 fa 7e 0a c4 e2 79 23 c9 c5 f9 fe c1 c5 fa 7f 00',
            avx2='c5 fe 6f 01 c4 e2 7d 23 0a c5 fd fe c1 c5 fe 7f 00'}
          hex(assert(enc[profile]))
        end
        advance(width);jump(loop)
      end
      mark(scalar);less_than(1,done)
      if arm then u32(0xb9400024);u32(0x79c00045);u32(0x0b050084);u32(0xb9000004)
      else hex('44 8b 09 44 0f bf 12 45 01 d1 44 89 08') end
      advance(1);jump(scalar);mark(done)
      if not arm and levels[instruction]>=2 then hex('c5 f8 77') end
      if arm then u32(0xd2800000) else hex('31 c0') end;return
    end
    if special=='bit_say' or special=='ilk_bit' then
      if #e[3]~=1 then fail('bit işlemi tek parametre ister') end
      generate(e[3][1])
      if special=='ilk_bit' then
        if arm then u32(0xdac00000);u32(0xdac01000)
        elseif Y.x64_bmi1 then
          hex('f3 48 0f bc c0')
        else

          hex('48 0f bc c8 48 c7 c0 40 00 00 00 48 0f 45 c1')
        end
      elseif arm and instruction~='scalar' then
        u32(0x9e670000);u32(0x0e205800);u32(0x0e31b800);u32(0x0e013c00)
      elseif arm then
        u32(0xaa0003e1);u32(0xd2800000);local loop,done=label(),label()
        u32(0xf100003f);patches[#patches+1]={#code,done,'cond0'};u32(0x54000000)
        mark(loop);u32(0xd1000422);u32(0x8a020021);u32(0x91000400);u32(0xf100003f)
        patches[#patches+1]={#code,loop,'cond1'};u32(0x54000001);mark(done)
      elseif Y.x64_popcnt then
        hex('f3 48 0f b8 c0')
      else

        hex('48 89 c1 48 d1 e9 48 ba');bytes(string.pack('<i8',0x5555555555555555))
        hex('48 21 d1 48 29 c8 48 89 c1 48 c1 e9 02 48 ba');bytes(string.pack('<i8',0x3333333333333333))
        hex('48 21 d0 48 21 d1 48 01 c8 48 89 c1 48 c1 e9 04 48 01 c8 48 ba');bytes(string.pack('<i8',0x0f0f0f0f0f0f0f0f))
        hex('48 21 d0 48 ba');bytes(string.pack('<i8',0x0101010101010101))
        hex('48 0f af c2 48 c1 e8 38')
      end
      return
    end
    if special=='nokta8_i16' then
      if #e[3]~=2 then fail('nokta8_i16 iki adres ister') end
      generate(e[3][1]);push();generate(e[3][2])
      if arm and instruction=='scalar' then
        u32(0xaa0003e1);pop(0);u32(0xaa0003e2);u32(0xd2800000)
        for i=0,7 do
          u32(0x79800043 | (i<<10));u32(0x79800024 | (i<<10));u32(0x9b047c63);u32(0x8b030000)
        end
      elseif arm then
        u32(0xaa0003e1);pop(0)
        for _,v in ipairs({0x3dc00000,0x3dc00021,0x0e61c002,0x4e61c003,0x4ea02842,0x4ea06862,0x5ef1b840,0x9e660000}) do u32(v) end
      elseif instruction~='scalar' then
        hex('48 89 c1');pop(0)
        local dot={
          sse2='f3 0f 6f 00 f3 0f 6f 09 66 0f 6f d0 66 0f d5 c1 66 0f e5 d1 66 0f 6f c8 66 0f 61 c2 66 0f 69 ca 66 0f 6f d0 66 0f 72 e2 1f 66 0f 6f d8 66 0f 62 c2 66 0f 6a da 66 0f d4 c3 66 0f 6f d1 66 0f 72 e2 1f 66 0f 6f d9 66 0f 62 ca 66 0f 6a da 66 0f d4 cb 66 0f d4 c1 66 0f 6f c8 66 0f 73 d9 08 66 0f d4 c1 66 48 0f 7e c0',
          avx='c5 fa 6f 00 c5 fa 6f 09 c5 f9 6f d0 c5 f9 d5 c1 c5 e9 e5 d1 c5 f9 6f c8 c5 f9 61 c2 c5 f1 69 ca c5 f9 6f d0 c5 e9 72 e2 1f c5 f9 6f d8 c5 f9 62 c2 c5 e1 6a da c5 f9 d4 c3 c5 f9 6f d1 c5 e9 72 e2 1f c5 f9 6f d9 c5 f1 62 ca c5 e1 6a da c5 f1 d4 cb c5 f9 d4 c1 c5 f9 6f c8 c5 f1 73 d9 08 c5 f9 d4 c1 c4 e1 f9 7e c0 c5 f8 77',
          avx2='c4 e2 7d 23 00 c4 e2 7d 23 09 c4 e2 7d 40 c1 c4 e3 7d 39 c1 01 c4 e2 7d 25 d0 c4 e2 7d 25 d9 c5 ed d4 d3 c4 e3 7d 39 d3 01 c5 e9 d4 d3 c5 e1 73 da 08 c5 e9 d4 d3 c4 e1 f9 7e d0 c5 f8 77',
        };hex(dot[(instruction=='avx512' or instruction=='avx512bw') and 'avx2' or instruction])
      else
        hex('48 89 c1');pop(0);hex('49 89 c2 45 31 c0')
        for i=0,7 do
          hex('49 0f bf 42');bytes(string.char(i*2));hex('48 0f bf 51');bytes(string.char(i*2))
          hex('48 0f af c2 49 01 c0')
        end
        hex('4c 89 c0')
      end
      return
    end
    if special=='dizi' then
      local count=e.count or (e[3][1] and (e[3][1].constant or (e[3][1][1]=='num' and e[3][1][2])))
      if #e[3]~=1 or not count or count<=0 or count>16777216 then fail('dizi 1..16777216 arasında sabit bayt boyutu ister') end
      local size=(count+7)//8;local base=slots;slots=slots+size
      if slots>2097152 then fail('16 MiB yığın çerçevesi sınırı') end
      if arm then frame_address(base*8) else hex('48 8d 85');u32(windows and base*8 or -slots*8) end
      return
    end
    local memtype,memop=special:match('^([iuf]%d+)_(%a+)$')
    if special=='adres_oku' or special=='adres_yaz' then memtype='adres';memop=special:sub(7) end
    if (numeric[memtype] or memtype=='adres') and (memop=='oku' or memop=='yaz') then
      local write=memop=='yaz'
      if arm and optimization>0 and (H.arm_memory_access(e[3],write,memtype) or H.arm_indexed_access(e[3],write,memtype)) then return end
      H.discard=false;memory_arguments(e[3],write)
      local width=memtype=='adres' and 64 or numeric[memtype][1]
      if arm then
        local stores={[8]=0x38216802,[16]=0x78217802,[32]=0xb8217802,[64]=0xf8217802}
        u32(write and stores[width] or (H.arm_load_reg[memtype] | (1<<16)))
        if write then u32(0xaa0203e0) end;return
      else
        local loads={[8]='48 0f b6 04 08',[16]='48 0f b7 04 48',[32]='8b 04 88',[64]='48 8b 04 c8'}
        local stores={[8]='88 14 08',[16]='66 89 14 48',[32]='89 14 88',[64]='48 89 14 c8'}
        hex(write and stores[width] or loads[width])
      end
      if write then if arm then u32(0xaa0203e0) else hex('48 89 d0') end end
      normalize(memtype);return
    end
    local memory={bayt_oku={2,false,false},bayt_yaz={3,true,false},['sayı_oku']={2,false,true},['sayı_yaz']={3,true,true}}
    if memory[special] then
      local m=memory[special];if #e[3]~=m[1] then fail('bellek işlemi parametre sayısı') end
      if arm and optimization>0 and (H.arm_memory_access(e[3],m[2],m[3] and 'i64' or 'u8') or H.arm_indexed_access(e[3],m[2],m[3] and 'i64' or 'u8')) then return end
      H.discard=false
      memory_arguments(e[3],m[2])
      if arm then
        local instruction=m[3] and (m[2] and 0xf8217802 or 0xf8617800) or (m[2] and 0x38216802 or 0x38616800)
        u32(instruction)
      else
        if m[3] then hex(m[2] and '48 89 14 c8' or '48 8b 04 c8')
        else hex(m[2] and '88 14 08' or '48 0f b6 04 08') end
      end
      if m[2] then if arm then u32(0xaa0203e0) else hex('48 89 d0') end end
      return
    end
    local indirect=e[2]=='çağır'
    local intrinsic=builtins[e[2]];local count=indirect and (#e[3]-1) or (intrinsic and intrinsic[2] or signatures[e[2]])
    if count==nil then fail('tanımsız işlev: '..e[2]) end
    if indirect then generate(e[3][1]);push() end
    local args={};for i=indirect and 2 or 1,#e[3] do args[#args+1]=e[3][i] end
    if not arm and optimization>0 and not indirect and count==#args and not (intrinsic and intrinsic[5]=='float64') then
      local regs=windows and {1,2,8,9} or {7,6,2,1,8,9}

      local last=0;for i,a in ipairs(args) do if not simple(a) then last=i end end
      if count<=#regs and last<count then
        for i=1,last do generate(args[i]);push() end
        for i=last,1,-1 do pop(regs[i]) end
        for i=last+1,count do generate_leaf(args[i],regs[i]) end
        if windows then hex('48 83 ec 20') end
        if intrinsic then
          external(intrinsic[1])
          if intrinsic[5]=='int' then hex('48 98') elseif intrinsic[5]=='void' then hex('31 c0') end
          normalize(intrinsic[4])
        else jump(entries[e[2]],false,true) end
        if windows then hex('48 83 c4 20') end
        return
      end
    end
    if arm and optimization>0 and not indirect and count==#args and count<=6 and not (intrinsic and intrinsic[5]=='float64') then

      local last=0;for i,a in ipairs(args) do if not H.pure(a) then last=i end end
      if last<count then
        local holds={}
        for i=1,last do generate(args[i]);push() end
        for i=last+1,count do
          local a=args[i]
          if simple(a) then holds[i]=false else generate(a);move_register(2+i,0);holds[i]=2+i end
        end
        for i=last,1,-1 do pop(i-1) end
        for i=last+1,count do if holds[i] then move_register(i-1,holds[i]) end end
        for i=last+1,count do if holds[i]==false then generate_leaf(args[i],i-1) end end
        if intrinsic then
          external(intrinsic[1])
          if intrinsic[5]=='int' then u32(0x93407c00) elseif intrinsic[5]=='void' then u32(0xd2800000) end
          normalize(intrinsic[4])
        else jump(entries[e[2]],false,true) end
        return
      end
    end
    for _,a in ipairs(args) do generate(a);push() end
    local xregs=windows and {1,2,8,9} or {7,6,2,1,8,9}
    local register_count=arm and 8 or #xregs
    local extra=math.max(0,count-register_count)
    local shadow=((windows and 32 or 0)+extra*8+15)//16*16

    if arm then if shadow>0 then u32(0xd10003ff | (shadow<<10)) end
    elseif shadow>0 then hex('48 81 ec');u32(shadow) end
    for i=1,count do
      local offset=shadow+(count-i)*16
      if i<=register_count then
        local reg=arm and (i-1) or xregs[i]
        if arm then u32(0xf94003e0 | ((offset//8)<<10) | reg)
        else bytes(string.char(reg>=8 and 0x4c or 0x48,0x8b,0x84 | ((reg&7)<<3),0x24));u32(offset) end
      else
        local dest=(windows and 32 or 0)+(i-register_count-1)*8
        if arm then u32(0xf94003e9 | ((offset//8)<<10));u32(0xf90003e9 | ((dest//8)<<10))
        else hex('4c 8b 94 24');u32(offset);hex('4c 89 94 24');u32(dest) end
      end
    end
    if indirect then
      local offset=shadow+count*16
      if arm then u32(0xf94003f0 | ((offset//8)<<10)) else hex('4c 8b 9c 24');u32(offset) end
    end
    if intrinsic then
      if intrinsic[5]=='float64' then for i=1,count do fp_in('f64',i-1,arm and i-1 or xregs[i]) end end
      external(intrinsic[1])
      if intrinsic[5]=='float64' then fp_out('f64') end
      if intrinsic[5]=='int' then
        if arm then u32(0x93407c00) else hex('48 98') end
      elseif intrinsic[5]=='void' then
        if arm then u32(0xd2800000) else hex('31 c0') end
      end
      normalize(intrinsic[4])
    elseif indirect then if arm then u32(0xd63f0200) else hex('41 ff d3') end
    else jump(entries[e[2]],false,true) end
    local release=shadow+(count+(indirect and 1 or 0))*16
    if release>0 then if arm then u32(0x910003ff | (release<<10)) else hex('48 81 c4');u32(release) end end
  elseif (op=='&&' or op=='||') and arm and optimization>0 then
    local f,done=label(),label();H.branch_false(e,f)
    generate({'num',1});jump(done);mark(f);generate({'num',0});mark(done);return
  elseif op=='&&' or op=='||' then
    local alternate,done=label(),label()
    generate(e[2]);jump(alternate,true)
    if op=='||' then generate({'num',1}) else generate({'!=',e[3],{'num',0}}) end
    jump(done);mark(alternate)
    if op=='&&' then generate({'num',0}) else generate({'!=',e[3],{'num',0}}) end
    mark(done)
  else

    if optimization>0 and (op=='/' or op=='%') and not (numeric[e.operand] or {}).float and pure_constant(e[3]) then
      local ok,d=pcall(constant_eval,e[3]);local shift
      local signed=not e.operand or numeric[e.operand][2]
      if ok and d~=0 and (not signed or d>0) and (d & (d-1))==0 then
        for i=0,63 do if d==(1<<i) then shift=i;break end end
      end

      if arm and signed and shift and shift>0 then shift=nil end
      if shift then
        generate(e[2])
        if shift==0 then if op=='%' then generate({'num',0}) end
        elseif not signed then
          if arm then
            u32(op=='/' and (0xd340fc00 | (shift<<16)) or (0xd3400000 | ((shift-1)<<10)))
          elseif op=='/' then hex('48 c1 e8');bytes(string.char(shift))
          else immediate((1<<shift)-1,1);hex('48 21 c8') end
        elseif arm then
          if op=='%' then move_register(2,0) end
          u32(0x937ffc01);u32(0xd340fc21 | ((64-shift)<<16));u32(0x8b010000)
          u32(0x9340fc00 | (shift<<16))
          if op=='%' then u32(0xcb000040 | (shift<<10)) end
        else
          if op=='%' then move_register(1,0) end
          hex('48 89 c2 48 c1 fa 3f 48 c1 ea');bytes(string.char(64-shift));hex('48 01 d0 48 c1 f8');bytes(string.char(shift))
          if op=='%' then hex('48 c1 e0');bytes(string.char(shift));hex('48 29 c1 48 89 c8') end
        end
        normalize(e.type);return
      end
    end
    if arm and optimization>0 and (H.arm_ops[op] or H.signed_cond[op]) and not H.is_float(e) then H.emit_arm_binary(e,0);return end
    generate(e[2])
    if optimization>0 and simple(e[3]) then
      if arm then move_register(1,0);generate_leaf(e[3],0) else generate_leaf(e[3],1) end
    elseif optimization>0 and temp_depth<#temp_registers and scratch_safe(e[3]) then
      temp_depth=temp_depth+1;local r=temp_registers[temp_depth];move_register(r,0);generate(e[3])
      if arm then move_register(1,r) else move_register(1,0);move_register(0,r) end
      temp_depth=temp_depth-1
    else
      push();generate(e[3]);if arm then pop(1) else move_register(1,0);pop(0) end
    end
    if (numeric[e.operand] or {}).float then
      local t=e.operand;fp_in(t,0,arm and 1 or 0);fp_in(t,1,arm and 0 or 1)
      local arithmetic={['+']=0x28,['-']=0x38,['*']=0x08,['/']=0x18}
      if arithmetic[op] then
        if arm then u32((t=='f32' and 0x1e210000 or 0x1e610000) | (arithmetic[op]<<8))
        else hex(t=='f32' and 'f3 0f' or 'f2 0f');bytes(string.char(({['+']=0x58,['-']=0x5c,['*']=0x59,['/']=0x5e})[op],0xc1)) end
        fp_out(t)
      else
        fp_compare(t)
        if arm then
          local cond=({['==']=0,['!=']=1,['<']=4,['<=']=9,['>']=12,['>=']=10})[op]
          u32(0x9a9f07e0 | ((cond~1)<<12))
        else
          hex('0f');bytes(string.char(({['==']=0x94,['!=']=0x95,['<']=0x92,['<=']=0x96,['>']=0x97,['>=']=0x93})[op],0xc0))
          if op=='!=' then hex('0f 9a c2 08 d0')
          elseif op=='==' or op=='<' or op=='<=' then hex('0f 9b c2 20 d0') end
          hex('48 0f b6 c0')
        end
      end
      return
    end
    if op=='>>' and e.operand and numeric[e.operand] and numeric[e.operand][1]<64 then
      local bits=numeric[e.operand][1]
      if arm then u32(0xd3400021 | ((bits-1)<<10)) else normalize('u'..bits) end
    end
    if op=='/' or op=='%' then
      local signed=not e.operand or numeric[e.operand][2]
      if arm then
        local c=H.leaf_constant(e[3])
        if not (c and c~=0) then
          local valid=label();u32(0xf100001f);patches[#patches+1]={#code,valid,'cond1'};u32(0x54000001)
          u32(0xd4200000);mark(valid)
        end
        u32(signed and 0x9ac00c22 or 0x9ac00822)
        if op=='/' then u32(0xaa0203e0) else u32(0x9b008440) end
      else
        local regular,done=label(),label()
        if signed then
          hex('48 83 f9 ff 0f 85');patches[#patches+1]={#code,regular,'rel32'};u32(0)
          hex(op=='/' and '48 f7 d8' or '31 c0');jump(done);mark(regular)
          hex('48 99 48 f7 f9')
        else hex('31 d2 48 f7 f1') end
        if op=='%' then hex('48 89 d0') end;mark(done)
      end
      normalize(e.type);return
    end
    if arm then
      local ops={['+']=0x8b000020,['-']=0xcb000020,['*']=0x9b007c20,['&']=0x8a000020,['|']=0xaa000020,['^']=0xca000020,['<<']=0x9ac02020,['>>']=0x9ac02420}
      if ops[op] then u32(ops[op]) else
        u32(0xeb00003f)
        local inverse={['==']=1,['!=']=0,['<']=10,['>=']=11,['>']=13,['<=']=12}
        if e.operand and numeric[e.operand] and not numeric[e.operand][2] then
          inverse={['==']=1,['!=']=0,['<']=2,['>=']=3,['>']=9,['<=']=8}
        end
        u32(0x9a9f07e0 | (assert(inverse[op])<<12))
      end
    else
      local ops={['+']='48 01 c8',['-']='48 29 c8',['*']='48 0f af c1',['&']='48 21 c8',['|']='48 09 c8',['^']='48 31 c8',['<<']='48 d3 e0',['>>']='48 d3 e8'}
      if ops[op] then hex(ops[op]) else
        local conditions={['==']=0x94,['!=']=0x95,['<']=0x9c,['>=']=0x9d,['>']=0x9f,['<=']=0x9e}
        if e.operand and numeric[e.operand] and not numeric[e.operand][2] then conditions={['==']=0x94,['!=']=0x95,['<']=0x92,['>=']=0x93,['>']=0x97,['<=']=0x96} end
        hex('48 39 c8 0f');bytes(string.char(assert(conditions[op])));hex('c0 48 0f b6 c0')
      end
    end
  end
  normalize(e.type)
end
local finish;local loops={};local peak_slots=0;local cleanups={}
local emit_block
local function emit_cleanups(first)
  for i=#cleanups,first,-1 do
    local list=cleanups[i]
    for j=#list,1,-1 do emit_block(list[j]) end
  end
end
emit_block=function(b)
  scopes[#scopes+1]={};cleanups[#cleanups+1]={}
  for _,n in ipairs(b) do
    local k=n[1]
    if k=='scope' then emit_block(n[2])
    elseif k=='defer' then local list=cleanups[#cleanups];list[#list+1]=n[2]
    elseif k=='update' then
      local lhs,t=n[2],n.type
      if lhs[1]=='var' and not lhs.global then
        local b=lhs.binding
        if arm and optimization>0 and b and b.reg and H.arm_ops[n[4]] and not numeric[t].float then H.emit_arm_binary({n[4],lhs,n[3],type=t,operand=t},b.reg)
        else generate({n[4],lhs,n[3],type=t,operand=t});local_save(b) end
      else
        local base=slots;local p={slot=slots+1};local old={slot=slots+2};local value={slot=slots+3};slots=slots+3
        if slots>2097152 then fail('16 MiB yığın çerçevesi aşıldı') end
        local addr
        if lhs.global then addr={'global_address',lhs.global}
        elseif lhs[1]=='field' then addr=field_address(lhs)
        else addr={'call','adres_ekle',{lhs[2],{'*',lhs[3],{'num',numeric[t][1]//8}}}} end
        local function v(b,ty) return {'var','',binding=b,type=ty} end
        local arithmetic={['+']=0x8b020021,['-']=0xcb020021,['&']=0x8a020021,['|']=0xaa020021,['^']=0xca020021}
        if arm and optimization>0 and H.arm_ops[n[4]] and numeric[t] and not numeric[t].float and H.arm_update(addr,n[3],n[4],t) then
        elseif optimization>0 and arithmetic[n[4]] and simple(n[3]) and numeric[t] and not numeric[t].float then

          generate(addr);local bits=numeric[t][1]
          if arm then
            u32(({[8]=0x39400001,[16]=0x79400001,[32]=0xb9400001,[64]=0xf9400001})[bits])
            generate_leaf(n[3],2);u32(arithmetic[n[4]])
            u32(({[8]=0x39000001,[16]=0x79000001,[32]=0xb9000001,[64]=0xf9000001})[bits])
          else
            generate_leaf(n[3],1)
            if bits==16 then hex('66') elseif bits==64 then hex('48') end
            bytes(string.char(({['+']=0x01,['-']=0x29,['&']=0x21,['|']=0x09,['^']=0x31})[n[4]]-(bits==8 and 1 or 0),0x08))
          end
        else
          generate(addr);local_save(p)
          generate({'call',t..'_oku',{v(p,'adres'),{'num',0}},type=t});local_save(old)
          generate({n[4],v(old,t),n[3],type=t,operand=t});local_save(value)
          generate({'call',t..'_yaz',{v(p,'adres'),{'num',0},v(value,t)},type=t})
        end
        peak_slots=math.max(peak_slots,slots);if slots==base+3 then slots=base end
      end
    elseif k=='kır' then local loop=loops[#loops];emit_cleanups(loop[3]+1);jump(loop[2])
    elseif k=='sürdür' then local loop=loops[#loops];emit_cleanups(loop[3]+1);jump(loop[1])
    elseif k=='store' then H.discard=arm and optimization>0;generate(memory_node(n[2],n[3]));H.discard=false
    elseif k==':=' then
      if scopes[#scopes][n[2]] then fail('yinelenen değişken: '..n[2]) end
      local b=n.binding
      if arm and optimization>0 and b.reg and (H.arm_ops[n[3][1]] or H.signed_cond[n[3][1]]) and not H.is_float(n[3]) then H.emit_arm_binary(n[3],b.reg);n.direct=true
      elseif arm and optimization>0 and b.reg and H.leaf_register(n[3]) then move_register(b.reg,H.leaf_register(n[3]));n.direct=true
      elseif arm and optimization>0 and b.reg and H.load_into(n[3],b.reg) then n.direct=true
      else generate(n[3]) end
      if not b.reg then slots=slots+1;b.slot=slots end
      if slots>2097152 then fail('16 MiB yığın çerçevesi aşıldı') end
      scopes[#scopes][n[2]]=b;if not n.direct then local_save(b) end
    elseif k=='=' then
      if n.global then generate({'call',(numeric[n.global.type] and n.global.type or 'adres')..'_yaz',{{'global_address',n.global},{'num',0},n[3]},type=n.global.type})
      else
        local s=n.binding or lookup(n[2])
        if arm and optimization>0 and type(s)=='table' and s.reg and (H.arm_ops[n[3][1]] or H.signed_cond[n[3][1]]) and not H.is_float(n[3]) then H.emit_arm_binary(n[3],s.reg)
        elseif arm and optimization>0 and type(s)=='table' and s.reg and H.leaf_register(n[3]) then move_register(s.reg,H.leaf_register(n[3]))
        elseif arm and optimization>0 and type(s)=='table' and s.reg and H.load_into(n[3],s.reg) then
        else generate(n[3]);local_save(s) end
      end
    elseif k=='eval' then generate(n[2])
    elseif k=='return' then
      generate(n[2]);local active=false;for _,list in ipairs(cleanups) do if #list>0 then active=true end end
      if active then
        local base=slots;slots=slots+1;if slots>2097152 then fail('16 MiB yığın çerçevesi aşıldı') end
        local saved={slot=slots};local_save(saved);emit_cleanups(1);local_load(saved)
        peak_slots=math.max(peak_slots,slots);if slots==base+1 then slots=base end
      end
      jump(finish)
    elseif k=='if' then
      local no,done=label(),label();H.branch_false(n[2],no);emit_block(n[3]);jump(done);mark(no)
      if n[4] then emit_block(n[4]) end;mark(done)
    elseif k=='while' then
      local start,step,done=label(),label(),label();loops[#loops+1]={step,done,#cleanups}
      if optimization>0 then

        local body,cond=label(),label();jump(cond);mark(body);emit_block(n[3]);mark(step);if n.step then emit_block(n.step) end
        mark(cond);H.branch_true(n[2],body);mark(done)
      else
        mark(start);H.branch_false(n[2],done);emit_block(n[3]);mark(step);if n.step then emit_block(n.step) end;jump(start);mark(done)
      end
      loops[#loops]=nil
    end
  end
  emit_cleanups(#cleanups);cleanups[#cleanups]=nil;scopes[#scopes]=nil
end
local unwind={}
if arka=='yeni' then
  local HD=arm and Y.arm_hedef(instruction=='neon') or Y.x64_hedef(windows)
  local E={
    u32=u32,hex=hex,bytes=bytes,label=label,mark=mark,jump=jump,
    immediate=immediate,normalize=normalize,external=external,
    entries=entries,data=data,builtins=builtins,
    global_relocations=global_relocations,
    unwind=unwind,
    kod_boy=function() return #code end,

    hiza=function(n,ust)
      if arm then
        local d=(-#code)%n
        if d<=ust then for _=1,d//4 do u32(0xd503201f) end end
      else
        Y.hizalar[#Y.hizalar+1]={#code,n,ust}
      end
    end,
    cbnz=function(r,l) patches[#patches+1]={#code,l,'cbnz'};u32(0xb5000000|r) end,
    cbz=function(r,l) patches[#patches+1]={#code,l,'cbz'};u32(0xb4000000|r) end,
    tbz=function(r,bit,l) patches[#patches+1]={#code,l,'tbz'};u32((((bit>>5)&1)<<31)|0x36000000|((bit&31)<<19)|r) end,
    tbnz=function(r,bit,l) patches[#patches+1]={#code,l,'tbnz'};u32((((bit>>5)&1)<<31)|0x37000000|((bit&31)<<19)|r) end,
    kosul_dal=function(l,c) condition_branch(l,c,0) end,
    kosul_dal64=function(l,c) condition_branch(l,0,0x80|c) end,
    mantik_anlik=H.encode_logical,
    generate=function(e) return generate(e) end,
    sayac_global=Y.sayac and globals.__t_sayac,
    exe=(emit=='exe'),
    opt=optimization,hata=fail}
  for _,fn in ipairs(functions) do
    location=fn.line or location
    fn.ir.giris_etiketi=entries[fn[1]]
    Y.derle(fn,E,HD)
  end
else
for _,fn in ipairs(functions) do
  local planned_frame=0
  local checkpoint={#code,#patches,#data,#relocations,#global_relocations,serial}
  for pass=1,2 do
  local function_start=#code
  mark(entries[fn[1]]);slots=#fn.saved;peak_slots=0;scopes={{}};finish=label()
  local frame_at,allocation_end,frame_end;local stack_parameters={}
  fn.bare=arm and fn.leaf and optimization>0 and planned_frame==0 and #fn.saved==0
  if fn.bare then

  elseif arm then
    u32(0xa9bf7bfd)
    if planned_frame>4096 then

      u32(0x910003f0);u32(0xd2800011 | ((planned_frame//4096)<<5))
      local probe=label();mark(probe);u32(0xd1400610);u32(0x3940021f);u32(0xf1000631);condition_branch(probe,1,0)
      if planned_frame%4096~=0 then u32(0xd1000210 | ((planned_frame%4096)<<10));u32(0x3940021f) end

      u32(0x910003f1)
      u32(0xd14003ff | ((planned_frame//4096)<<10));u32(0xd10003ff | ((planned_frame%4096)<<10))
      u32(0x910003fd)
    else frame_at=#code;u32(0);u32(0x910003fd) end
  else
    hex('55');if not windows then hex('48 89 e5') end
    if planned_frame>4096 then
      hex('49 89 e3 b8');u32(planned_frame)
      local probe,last=label(),label();mark(probe)
      hex('48 3d 00 10 00 00');condition_branch(last,0,0x82)
      hex('49 81 eb 00 10 00 00 41 f6 03 00 48 2d 00 10 00 00');jump(probe)
      mark(last);hex('49 29 c3 41 f6 03 00')
    end
    hex('48 81 ec');frame_at=#code;u32(0);allocation_end=#code-function_start
    if windows then hex('48 89 e5');frame_end=#code-function_start end
  end
  local saved_offsets={}
  for i,r in ipairs(fn.saved) do
    if arm and i%2==1 and fn.saved[i+1] then u32(0xa90003a0 | ((i-1)<<15) | (fn.saved[i+1]<<10) | r)
    elseif arm and i%2==1 then u32(0xf90003a0 | ((i-1)<<10) | r)
    elseif not arm then bytes(string.char(r>=8 and 0x4c or 0x48,0x89,0x85 | ((r&7)<<3)));u32(windows and (i-1)*8 or -i*8) end
    saved_offsets[#saved_offsets+1]={r,(i-1)*8,#code-function_start}
  end
  local prologue_size=#code-function_start
  for i,param in ipairs(fn[2]) do
    if scopes[1][param] then fail('yinelenen parametre: '..param) end
    local b=fn.params[i];if not b.reg then slots=slots+1;b.slot=slots end;scopes[1][param]=b
    if arm and i<=8 then
      if b.reg then move_register(b.reg,i-1) else move_register(0,i-1);local_save(b) end
    elseif arm then
      if planned_frame>4096 then u32(0xf9400220 | (((16+(i-9)*8)//8)<<10))
      else stack_parameters[#stack_parameters+1]={#code,16+(i-9)*8};u32(0) end
      local_save(b)
    else
      local regs=windows and {1,2,8,9} or {7,6,2,1,8,9};local r=regs[i]
      if r then bytes(string.char(r>=8 and 0x4c or 0x48,0x89,0xc0 | ((r&7)<<3)))
      else hex('48 8b 85');stack_parameters[#stack_parameters+1]={#code,windows and (48+(i-5)*8) or (16+(i-7)*8)};u32(0) end
      local_save(b)
    end
  end
  emit_block(fn[3]);assert(temp_depth==0);generate({'num',0});mark(finish)
  local frame=(math.max(slots,peak_slots)*8+15)//16*16
  if frame>16773120 then fail('yığın çerçevesi en fazla 16 MiB - 4 KiB olabilir') end
  if pass==1 then
    planned_frame=frame
    for j,t in ipairs({code,patches,data,relocations,global_relocations}) do for i=#t,checkpoint[j]+1,-1 do t[i]=nil end end
    for i=checkpoint[6]+1,serial do labels[i]=nil end;serial=checkpoint[6]
  else
  assert(frame==planned_frame,'yığın boyutlandırma geçişleri uyuşmuyor')
  local immediate=frame==4096 and 0x400400 or (frame<<10)
  local reserve=arm and (0xd10003ff | immediate) or frame
  local encoded=string.pack('<I4',reserve)
  if frame_at then for i=1,4 do code[frame_at+i]=encoded:byte(i) end end
  for _,p in ipairs(stack_parameters) do
    local off=(arm or windows) and frame+p[2] or p[2]
    local value=string.pack('<I4',arm and (0xf94003a0 | ((off//8)<<10)) or off);for i=1,4 do code[p[1]+i]=value:byte(i) end
  end
  for i,r in ipairs(fn.saved) do
    if arm and i%2==1 and fn.saved[i+1] then u32(0xa94003a0 | ((i-1)<<15) | (fn.saved[i+1]<<10) | r)
    elseif arm and i%2==1 then u32(0xf94003a0 | ((i-1)<<10) | r)
    elseif not arm then bytes(string.char(r>=8 and 0x4c or 0x48,0x8b,0x85 | ((r&7)<<3)));u32(windows and (i-1)*8 or -i*8) end
  end
  if fn.bare then assert(frame==0);u32(0xd65f03c0)
  elseif arm then
    if frame>4096 then u32(0x914003ff | ((frame//4096)<<10));u32(0x910003ff | ((frame%4096)<<10))
    else u32(0x910003ff | immediate) end;u32(0xa8c17bfd);u32(0xd65f03c0)
  elseif windows then hex('48 8d a5');u32(frame);hex('5d c3')
  else hex('c9 c3') end
  unwind[#unwind+1]={function_start,#code,frame,saved_offsets,prologue_size,allocation_end,frame_end}
end
  end
end
end
for _,st in ipairs(Y.simd_stub_order) do
  if arm then
    local d=(-#code)%64; for _=1,d//4 do u32(0xd503201f) end
    mark(st.lbl); hex(st.blob); u32(0xd65f03c0)
  else
    Y.hizalar[#Y.hizalar+1]={#code,64,63}
    mark(st.lbl)
    hex('58')
    if st.frame<128 then hex('48 89 44 24');bytes(string.char(st.frame))
    else hex('48 89 84 24');u32(st.frame) end
    hex(st.blob)
    hex('c2 08 00')
  end
end
local process_entry
if linux then
  process_entry=#code
  if platform=='android' then
    -- Android Bionic CRT startup: _start(raw_stack, NULL, main, structors).
    -- Bionic parses argc/argv/envp from the raw kernel stack in __libc_init.
    Y.android_structors_label=label()
    u32(0x910003e0) -- mov x0, sp
    u32(0xaa1f03e1) -- mov x1, xzr (unused on Bionic)
    Y.address_register(entries[main_entry],2)
    Y.address_register(Y.android_structors_label,3)
    external(builtins.__t_libc_init[1])
    u32(0xd4200000) -- unreachable if __libc_init behaves as specified
    if #code%8~=0 then u32(0xd503201f) end
    mark(Y.android_structors_label)
    -- structors_array_t: preinit, init, fini, legacy ctors (none in Tony).
    for _=1,4 do u32(0) end
  elseif arm then
    u32(0xd280001d);u32(0xd280001e);u32(0xaa0003e5)
    u32(0xf94003e1);u32(0x910023e2);u32(0x910003e6)
    address(entries[main_entry]);u32(0xd2800003);u32(0xd2800004)
    external(builtins.__t_libc_start[1])
    u32(0xd4200000)
  else
    hex('31 ed 49 89 d1 5e 48 89 e2 48 83 e4 f0 50 54 45 31 c0 31 c9')
    address(entries[main_entry]);hex('48 89 c7')
    external(builtins.__t_libc_start[1])
    hex('0f 0b')
  end
end
for _,d in ipairs(data) do mark(d[1]);bytes(d[2]) end

Y.yeni_konum=function(x) return x end
function Y.kisalt()
  if arm or os.getenv('YB_KISALT_YOK') then return end
  local ogeler={}
  for _,p in ipairs(patches) do
    if p[4]=='jmp' then
      ogeler[#ogeler+1]={anahtar=(p[1]-1)*2+1,tur='d',bas=p[1]-1,uzun=5,kisa=2,
                         op=0xeb,p=p,kisa_mi=false}
    elseif p[4]=='jcc' then
      ogeler[#ogeler+1]={anahtar=(p[1]-2)*2+1,tur='d',bas=p[1]-2,uzun=6,kisa=2,
                         op=0x70|(code[p[1]]&0x0f),p=p,kisa_mi=false}
    end
  end
  for _,h in ipairs(Y.hizalar) do
    ogeler[#ogeler+1]={anahtar=h[1]*2-1,tur='h',at=h[1],n=h[2],ust=h[3],dolgu=0}
  end
  if #ogeler==0 then return end
  table.sort(ogeler,function(a,b) return a.anahtar<b.anahtar end)

  local kum={}
  local function kumule()
    local t=0
    for k,o in ipairs(ogeler) do
      if o.tur=='d' then t=t+(o.kisa_mi and (o.kisa-o.uzun) or 0)
      else t=t+o.dolgu end
      kum[k]=t
    end
  end
  local function kaydir(anahtar)
    local lo,hi,r=1,#ogeler,0
    while lo<=hi do
      local m=(lo+hi)//2
      if ogeler[m].anahtar<anahtar then r=m; lo=m+1 else hi=m-1 end
    end
    return r>0 and kum[r] or 0
  end
  local function hiza_payi(a,b)
    if a>b then a,b=b,a end
    local n=0
    for _,o in ipairs(ogeler) do
      if o.tur=='h' and o.at>a and o.at<=b then n=n+o.n-1 end
    end
    return n
  end
  local function hizalari_hesapla()
    kumule()
    for _,o in ipairs(ogeler) do
      if o.tur=='h' then
        local y=o.at+kaydir(o.anahtar)
        local d=(-y)%o.n
        o.dolgu=(d<=o.ust) and d or 0
        kumule()
      end
    end
  end

  hizalari_hesapla()
  local tur=0
  repeat
    local degisti=false
    tur=tur+1
    kumule()
    for _,o in ipairs(ogeler) do
      if o.tur=='d' and not o.kisa_mi then
        local hedef=assert(labels[o.p[2]])
        local yb=o.bas+kaydir(o.anahtar)
        local yh=hedef+kaydir(hedef*2)
        local uz=yh-(yb+o.kisa)
        local pay=hiza_payi(o.bas,hedef)
        if uz-pay>=-128 and uz+pay<=127 then
          o.kisa_mi=true; degisti=true; kumule()
        end
      end
    end
  until not degisti or tur>20
  hizalari_hesapla()

  local nop={[1]={0x90},[2]={0x66,0x90},[3]={0x0f,0x1f,0x00},
             [4]={0x0f,0x1f,0x40,0x00},[5]={0x0f,0x1f,0x44,0x00,0x00},
             [6]={0x66,0x0f,0x1f,0x44,0x00,0x00},
             [7]={0x0f,0x1f,0x80,0x00,0x00,0x00,0x00},
             [8]={0x0f,0x1f,0x84,0x00,0x00,0x00,0x00,0x00},
             [9]={0x66,0x0f,0x1f,0x84,0x00,0x00,0x00,0x00,0x00}}
  local yeni={}
  local i=1
  local kisaltilan=0
  for _,o in ipairs(ogeler) do
    local son=(o.tur=='d') and o.bas or o.at
    while i<=son do yeni[#yeni+1]=code[i]; i=i+1 end
    if o.tur=='h' then
      local kaldi=o.dolgu
      while kaldi>0 do
        local k=kaldi>9 and 9 or kaldi
        for _,v in ipairs(nop[k]) do yeni[#yeni+1]=v end
        kaldi=kaldi-k
      end
    elseif o.kisa_mi then
      yeni[#yeni+1]=o.op; yeni[#yeni+1]=0
      o.yeni_at=#yeni-1
      kisaltilan=kisaltilan+1
      i=o.bas+o.uzun+1
    else
      for j=1,o.uzun do yeni[#yeni+1]=code[o.bas+j] end
      o.yeni_at=#yeni-4
      i=o.bas+o.uzun+1
    end
  end
  while i<=#code do yeni[#yeni+1]=code[i]; i=i+1 end

  for _,p in ipairs(patches) do
    if p[4]~='jmp' and p[4]~='jcc' then p[1]=p[1]+kaydir(p[1]*2) end
  end
  for _,o in ipairs(ogeler) do
    if o.tur=='d' then o.p[1]=o.yeni_at; if o.kisa_mi then o.p[3]='rel8' end end
  end
  for l,v in pairs(labels) do labels[l]=v+kaydir(v*2) end
  for _,r in ipairs(relocations) do r[1]=r[1]+kaydir(r[1]*2) end
  for _,r in ipairs(global_relocations) do r[1]=r[1]+kaydir(r[1]*2) end
  code=yeni

  Y.yeni_konum=function(x) return x+kaydir(x*2) end
  if os.getenv('YB_SAY') then
    io.stderr:write(string.format('kisaltilan dal %d/%d, kod %d bayt\n',
      kisaltilan,#ogeler,#code))
  end
end
Y.kisalt()

if process_entry then process_entry=Y.yeni_konum(process_entry) end
for _,u in ipairs(unwind) do
  local bas=Y.yeni_konum(u[1])

  for _,so in ipairs(u[4]) do so[3]=Y.yeni_konum(u[1]+so[3])-bas end
  u[5]=Y.yeni_konum(u[1]+u[5])-bas
  if u[6] then u[6]=Y.yeni_konum(u[1]+u[6])-bas end
  if u[7] then u[7]=Y.yeni_konum(u[1]+u[7])-bas end
  u[2]=Y.yeni_konum(u[2]); u[1]=bas
end
for _,p in ipairs(patches) do
  local at,dest,kind=p[1],assert(labels[p[2]]),p[3];local v
  if kind=='rel8' then
    local d=dest-at-1
    assert(d>=-128 and d<=127,'kisa dal menzili asildi')
    code[at+1]=d&0xff
    goto sonraki
  elseif kind=='rel32' then v=(dest-at-4)&0xffffffff
  elseif kind:sub(1,4)=='cond' then
    local d=(dest-at)//4;assert(d>=-262144 and d<262144,'dal uzaklığı aşıldı')
    v=0x54000000 | ((d&0x7ffff)<<5) | tonumber(kind:sub(5))
  elseif kind=='adr' then
    local d=dest-at;assert(d>=-1048576 and d<1048576,'metin uzaklığı aşıldı')
    v=0x10000000 | ((d&3)<<29) | (((d>>2)&0x7ffff)<<5)
  elseif kind=='tbz' or kind=='tbnz' then
    local delta=dest-at;assert(delta%4==0);local d=delta//4
    assert(d>=-8192 and d<8192,'tbz uzaklığı aşıldı')
    local orig=code[at+1]|(code[at+2]<<8)|(code[at+3]<<16)|(code[at+4]<<24)
    v=(orig&0xfff8001f)|((d&0x3fff)<<5)
  else
    local delta=dest-at;assert(delta%4==0);local d=delta//4
    local compare=kind=='cbz' or kind=='cbnz'
    local bits=compare and 19 or 26
    assert(d>=-(1<<(bits-1)) and d<(1<<(bits-1)),'dal uzaklığı aşıldı')
    v=compare and ((kind=='cbz' and 0xb4000000 or 0xb5000000) | (code[at+1]&0x1f) | ((d&0x7ffff)<<5)) or ((kind=='bl' and 0x94000000 or 0x14000000) | (d&0x3ffffff))
  end
  local s=string.pack('<I4',v);for i=1,4 do code[at+i]=s:byte(i) end
  ::sonraki::
end
if Y.sayac then
  local f=assert(io.open(Y.sayac.dosya,'w'))
  for i,r in ipairs(Y.sayac.liste) do f:write(string.format('%d %s %d %x %x\n',i-1,r[1],r[2],r[3],r[4] or r[3])) end
  f:close()
  f=assert(io.open(Y.sayac.dosya..'.imza','w'))
  for fn,im in pairs(Y.sayac.imza or {}) do f:write(fn,' ',im,'\n') end
  f:close()
  f=assert(io.open(Y.sayac.dosya..'.dokum','w'))
  for _,o in ipairs(Y.sayac.dokum or {}) do f:write(string.format('%d\n',o)) end
  f:close()
end
if symbol_map then

  local f=assert(io.open(symbol_map,'w'))
  for _,fn in ipairs(functions) do f:write(string.format('%x %s\n',labels[entries[fn[1]]],fn[1])) end
  for _,st in ipairs(Y.simd_stub_order) do f:write(string.format('%x %s\n',labels[st.lbl],st.lbl)) end
  f:close()
end
local used={};for _,r in ipairs(relocations) do used[r[2]]=true end
local names,remap={},{}
for i,n in ipairs(externs) do if used[i] then names[#names+1]=n;remap[i]=#names end end
for _,r in ipairs(relocations) do r[2]=remap[r[2]] end
externs=names
local parts={};for _,v in ipairs(code) do parts[#parts+1]=string.char(v) end
local machine=table.concat(parts)
local function patch_global_addresses(text_base,global_base)
  local function patch(at,v) machine=machine:sub(1,at)..string.pack('<I4',v&0xffffffff)..machine:sub(at+5) end
  for _,r in ipairs(global_relocations) do
    local dest=r[2].text_label and (text_base+assert(labels[r[2].text_label])) or (global_base+r[2].offset)
    if arm then
      dest=dest+(r.extra or 0)
      local d=dest//4096-(text_base+r[1])//4096
      if d< -1048576 or d>=1048576 then fail('statik veri ADRP uzaklığı aşıldı') end
      local rd=string.unpack('<I4',machine,r[1]+1)&0x1f
      patch(r[1],0x90000000 | ((d&3)<<29) | (((d>>2)&0x7ffff)<<5) | rd)
      if r.opcode then
        if dest%r.width~=0 then fail('genel değişken hizası: '..tostring(r[2].name)) end
        patch(r[1]+4,r.opcode | (((dest%4096)//r.width)<<10))
      else patch(r[1]+4,0x91000000 | ((dest%4096)<<10) | (rd<<5) | rd) end
    else
      dest=dest+(r.extra or 0)
      local d=dest-(text_base+r[1]+4+(r.bias or 0));if d< -2147483648 or d>2147483647 then fail('statik veri uzaklığı aşıldı') end
      patch(r[1],d)
    end
  end
end

local function p32(...) local a={...};for i,v in ipairs(a) do a[i]=string.pack('<I4',v) end;return table.concat(a) end
local function p64(n) return string.pack('<I8',n) end
local function name(s) return s..string.rep('\0',16-#s) end
if linux then

  local function align(n,a) return (n+a-1)//a*a end
  local function p16(n) return string.pack('<I2',n) end
  local page=arm and 65536 or 4096
  local interpreter=platform=='android' and '/system/bin/linker64' or (arm and '/lib/ld-linux-aarch64.so.1' or '/lib64/ld-linux-x86-64.so.2')
  local phnum=8;local meta=string.rep('\0',64+phnum*56)
  local function append(s,a)
    meta=meta..string.rep('\0',align(#meta,a or 1)-#meta)
    local at=#meta;meta=meta..s;return at
  end
  local interp_at=append(interpreter..'\0')
  local needs_math=false;for _,n in ipairs(externs) do if math_symbols[n] then needs_math=true end end
  local strings='\0'..(platform=='android' and 'libc.so' or 'libc.so.6')..'\0';local math_string=#strings;if needs_math then strings=strings..(platform=='android' and 'libm.so' or 'libm.so.6')..'\0' end;local symbols={string.rep('\0',24)}
  for _,n in ipairs(externs) do
    symbols[#symbols+1]=p32(#strings)..string.char(0x12,0)..p16(0)..p64(0)..p64(0)
    strings=strings..n..'\0'
  end
  local str_at=append(strings);local sym_at=append(table.concat(symbols),8)
  local chain={p32(1,#symbols,1,0)}
  for i=1,#externs do chain[#chain+1]=p32(i<#externs and i+1 or 0) end
  local hash_at=append(table.concat(chain),8)
  local text_at=align(#meta,page);local rw_at=align(text_at+#machine,page)
  local got_at=rw_at;local rela_at=align(got_at+#externs*8,8)
  local relas={}
  for i=1,#externs do
    relas[#relas+1]=p64(got_at+(i-1)*8)..p64((i<<32) | (arm and 1025 or 6))..p64(0)
  end
  local rela=table.concat(relas);local dynamic_at=rela_at+#rela
  local tags={{1,1},{5,str_at},{10,#strings},{6,sym_at},{11,24},{4,hash_at},{7,rela_at},{8,#rela},{9,24},{21,0},{30,8},{0x6ffffffb,0x08000001},{0,0}}
  if needs_math then table.insert(tags,2,{1,math_string}) end
  local dynamic={};for _,v in ipairs(tags) do dynamic[#dynamic+1]=p64(v[1])..p64(v[2]) end
  dynamic=table.concat(dynamic)
  local rw=string.rep('\0',rela_at-rw_at)..rela..dynamic
  rw=rw..string.rep('\0',align(#rw,page)-#rw)
  local function patch(at,value) machine=machine:sub(1,at)..p32(value&0xffffffff)..machine:sub(at+5) end
  for _,r in ipairs(relocations) do
    local got=got_at+(r[2]-1)*8
    if arm then
      local d=(got//4096)-((text_at+r[1])//4096)
      assert(d>=-1048576 and d<1048576,'GOT ADRP uzaklığı aşıldı')
      patch(r[1],0x90000010 | ((d&3)<<29) | (((d>>2)&0x7ffff)<<5))
      patch(r[1]+4,0xf9400210 | (((got%4096)//8)<<10))
    else patch(r[1],got-(text_at+r[1]+4)) end
  end
  local relro_size=#rw+readonly_size;local global_at=rw_at+#rw
  Y.rw_mem=#rw+#global_bytes
  patch_global_addresses(text_at,global_at);rw=rw..global_bytes:sub(1,Y.file_globals)
  local function ph(t,flags,at,size,alignment,memsize)
    return p32(t,flags)..p64(at)..p64(at)..p64(at)..p64(size)..p64(memsize or size)..p64(alignment)
  end
  local phdr=ph(6,4,64,phnum*56,8)..ph(3,4,interp_at,#interpreter+1,1)
    ..ph(1,4,0,#meta,page)..ph(1,5,text_at,#machine,page)..ph(1,6,rw_at,#rw,page,Y.rw_mem)
    ..ph(2,6,dynamic_at,#dynamic,8)..ph(0x6474e551,6,0,0,16)..ph(0x6474e552,4,rw_at,relro_size,1)
  local header='\127ELF'..string.char(2,1,1,0)..string.rep('\0',8)..p16(3)..p16(arm and 183 or 62)..p32(1)
    ..p64(text_at+process_entry)..p64(64)..p64(0)..p32(0)..p16(64)..p16(56)..p16(phnum)..p16(0)..p16(0)..p16(0)
  assert(#header==64 and #phdr==phnum*56)
  meta=header..phdr..meta:sub(64+phnum*56+1)
  local executable=meta..string.rep('\0',text_at-#meta)..machine..string.rep('\0',rw_at-text_at-#machine)..rw
  local out=assert(io.open(output,'wb'));out:write(executable);out:close()
  if package.config:sub(1,1)=='/' then
    local quoted="'"..output:gsub("'", "'\\''").."'"
    if not os.execute('chmod +x '..quoted) then fail('ELF çalıştırma izni ayarlanamadı') end
  end
  print(string.format('%s: %s ELF64 PIE %s / %s, %d bayt makine kodu',output,platform=='android' and 'Android Bionic' or 'Linux',target,instruction,#machine))
  return
end
if windows then

  local function align(n,a) return (n+a-1)//a*a end
  local function p16(n) return string.pack('<I2',n) end
  local text_rva=0x1000
  local import_rva=align(text_rva+#machine,4096)
  local groups={}
  for i,n in ipairs(externs) do
    local dll=kernel32[n] and 'KERNEL32.dll' or 'msvcrt.dll'
    if not groups[dll] then groups[dll]={} end
    groups[dll][#groups[dll]+1]={i,n}
  end
  local dlls={};for n in pairs(groups) do dlls[#dlls+1]=n end;table.sort(dlls)
  local imports=string.rep('\0',20*(#dlls+1));local descriptors={};local iat={}
  local function append(s,a)
    imports=imports..string.rep('\0',align(#imports,a or 1)-#imports)
    local off=#imports;imports=imports..s;return off
  end
  local function replace32(s,at,v) return s:sub(1,at)..p32(v)..s:sub(at+5) end
  for _,dll in ipairs(dlls) do
    local names={};for _,entry in ipairs(groups[dll]) do names[#names+1]=import_rva+append(p16(0)..entry[2]..'\0',2) end
    local thunk={};for _,rva in ipairs(names) do thunk[#thunk+1]=p64(rva) end;thunk[#thunk+1]=p64(0)
    local ilt=append(table.concat(thunk),8);local table_at=append(table.concat(thunk),8)
    local dll_at=append(dll..'\0')
    for j,entry in ipairs(groups[dll]) do iat[entry[1]]=import_rva+table_at+(j-1)*8 end
    descriptors[#descriptors+1]=p32(import_rva+ilt,0,0,import_rva+dll_at,import_rva+table_at)
  end
  local desc=table.concat(descriptors);imports=desc..imports:sub(#desc+1)
  for _,r in ipairs(relocations) do
    local d=iat[r[2]]-(text_rva+r[1]+4)
    machine=replace32(machine,r[1],d&0xffffffff)
  end
  local pdata_rva=align(import_rva+#imports,4096)
  local pdata,unwind_bytes={},''
  for _,fn in ipairs(unwind) do
    local frame=fn[3]
    local codes=''

    for i=#fn[4],1,-1 do
      local r=fn[4][i]
      if r[2]<=524280 then codes=codes..string.char(r[3],(r[1]<<4)|4)..p16(r[2]//8)
      else codes=codes..string.char(r[3],(r[1]<<4)|5)..p32(r[2]) end
    end

    if not fn.rsp then codes=codes..string.char(fn[7],3) end
    if frame>0 then codes=codes..(frame<=524280 and (string.char(fn[6],1)..p16(frame//8)) or (string.char(fn[6],0x11)..p32(frame))) end
    if not fn.rsp then codes=codes..string.char(1,0x50) end
    local info=string.char(1,fn[5],#codes//2,fn.rsp and 0 or 5)..codes
    info=info..string.rep('\0',align(#info,4)-#info)
    pdata[#pdata+1]=p32(text_rva+fn[1],text_rva+fn[2],pdata_rva+#unwind*12+#unwind_bytes)
    unwind_bytes=unwind_bytes..info
  end
  local pdata_bytes=table.concat(pdata)..unwind_bytes

  local reloc_rva=align(pdata_rva+math.max(#pdata_bytes,1),4096)

  local reloc=p32(0,12)..p16(0)..p16(0)
  local sections={{'.text',text_rva,machine,0x60000020},{'.idata',import_rva,imports,0xc0000040},
    {'.pdata',pdata_rva,pdata_bytes,0x40000040},{'.reloc',reloc_rva,reloc,0x42000040}}
  local global_rva=align(reloc_rva+#reloc,4096)
  if readonly_size>0 then sections[#sections+1]={'.rdata',global_rva,global_bytes:sub(1,readonly_size),0x40000040} end

  if #global_bytes>readonly_size then sections[#sections+1]={'.data',global_rva+readonly_size,global_bytes:sub(readonly_size+1,Y.file_globals),0xc0000040,#global_bytes-readonly_size} end
  patch_global_addresses(text_rva,global_rva);sections[1][3]=machine
  local headers_size=align(128+4+20+240+#sections*40,512)
  local directories={};for i=1,16 do directories[i]=p32(0,0) end
  directories[2]=p32(import_rva,20*(#dlls+1))
  directories[4]=p32(pdata_rva,#unwind*12)
  directories[6]=p32(reloc_rva,#reloc)
  local optional=p16(0x20b)..string.char(0,1)..p32(align(#machine,512),align(#imports,512)+align(#pdata_bytes,512)+512+align(#global_bytes,512),0,
    text_rva+labels[entries['__t_giriş']],text_rva)..p64(0x140000000)..p32(4096,512)..p16(6)..p16(0)..p16(0)..p16(0)..p16(6)..p16(0)
    ..p32(0,#global_bytes>0 and align(global_rva+#global_bytes,4096) or align(reloc_rva+#reloc,4096),headers_size,0)..p16(3)..p16(0x160)
    ..p64(8*1024*1024)..p64(16384)..p64(1024*1024)..p64(4096)..p32(0,16)..table.concat(directories)
  assert(#optional==240)
  local dos='MZ'..string.rep('\0',58)..p32(128)..string.rep('\0',64)
  local header=dos..'PE\0\0'..p16(0x8664)..p16(#sections)..p32(0,0,0)..p16(240)..p16(0x22)..optional
  local raw_offset=headers_size;local contents={}
  for _,section in ipairs(sections) do
    local raw_size=align(#section[3],512)
    header=header..section[1]..string.rep('\0',8-#section[1])..p32(section[5] or #section[3],section[2],raw_size,raw_size>0 and raw_offset or 0,0,0)..p16(0)..p16(0)..p32(section[4])
    contents[#contents+1]=section[3]..string.rep('\0',raw_size-#section[3]);raw_offset=raw_offset+raw_size
  end
  local out=assert(io.open(output,'wb'));out:write(header..string.rep('\0',headers_size-#header)..table.concat(contents));out:close()
  print(string.format('%s: Windows PE32+ x86_64 / %s, %d bayt makine kodu',output,instruction,#machine))
  return
end
if emit=='exe' then
  local function write_macho()

  local function align(n,a) return (n+a-1)//a*a end
  local function zeros(n) return string.rep('\0',n) end
  local function be32(...) local a={...};for i,v in ipairs(a) do a[i]=string.pack('>I4',v) end;return table.concat(a) end
  local sha256_k={0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
    0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
    0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
    0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
    0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
    0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
    0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
    0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2}
  local sha256_w={}
  local sunpack,spack=string.unpack,string.pack
  local function sha256(s)
    local k,w=sha256_k,sha256_w
    local h0,h1,h2,h3,h4,h5,h6,h7=0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19
    local bytes=#s;local tail_at=(bytes//64)*64+1
    local tail=s:sub(tail_at)..'\128'..zeros((55-bytes)%64)..spack('>I8',bytes*8)
    local full=tail_at-1
    local src,lim,at=s,full,1
    while true do
      while at<=lim do
        w[1],w[2],w[3],w[4],w[5],w[6],w[7],w[8],w[9],w[10],w[11],w[12],w[13],w[14],w[15],w[16]=sunpack('>I4I4I4I4I4I4I4I4I4I4I4I4I4I4I4I4',src,at)
        at=at+64
        for i=17,64 do
          local x,y=w[i-15],w[i-2]
          local s0=(((x>>7)|(x<<25))~((x>>18)|(x<<14))~(x>>3))&0xffffffff
          local s1=(((y>>17)|(y<<15))~((y>>19)|(y<<13))~(y>>10))&0xffffffff
          w[i]=(w[i-16]+s0+w[i-7]+s1)&0xffffffff
        end
        local a,b,c,d,e,f,g,j=h0,h1,h2,h3,h4,h5,h6,h7
        for i=1,64 do
          local ep1=(((e>>6)|(e<<26))~((e>>11)|(e<<21))~((e>>25)|(e<<7)))&0xffffffff
          local ch=((e&f)~((~e)&g))&0xffffffff
          local t=(j+ep1+ch+k[i]+w[i])&0xffffffff
          local ep0=(((a>>2)|(a<<30))~((a>>13)|(a<<19))~((a>>22)|(a<<10)))&0xffffffff
          local maj=((a&b)~(a&c)~(b&c))&0xffffffff
          j,g,f,e,d,c,b,a=g,f,e,(d+t)&0xffffffff,c,b,a,(t+ep0+maj)&0xffffffff
        end
        h0=(h0+a)&0xffffffff;h1=(h1+b)&0xffffffff;h2=(h2+c)&0xffffffff;h3=(h3+d)&0xffffffff
        h4=(h4+e)&0xffffffff;h5=(h5+f)&0xffffffff;h6=(h6+g)&0xffffffff;h7=(h7+j)&0xffffffff
      end
      if src==tail then break end
      src,lim,at=tail,#tail,1
    end
    return spack('>I4I4I4I4I4I4I4I4',h0,h1,h2,h3,h4,h5,h6,h7)
  end
  local function uleb(n)
    local s={};repeat local v=n&127;n=n>>7;s[#s+1]=string.char(v|(n>0 and 128 or 0)) until n==0;return table.concat(s)
  end
  local function path_command(cmd,head,path)
    local s=head..path..'\0';return p32(cmd,align(8+#s,8))..s..zeros(align(8+#s,8)-8-#s)
  end
  local dylinker=path_command(0xe,p32(12),'/usr/lib/dyld')
  local dylib=path_command(0xc,p32(24,0,0x10000,0x10000),'/usr/lib/libSystem.B.dylib')
  local page,base=arm and 16384 or 4096,0x100000000
  local count=#externs;local writable=#global_bytes-readonly_size
  local data_file=Y.file_globals-readonly_size;local bss=writable-data_file
  local const_size=align(count*8,page)+align(readonly_size,page)
  local nsegments=3+(const_size>0 and 1 or 0)+(writable>0 and 1 or 0)
  local nsections=1+(count>0 and 2 or 0)+(readonly_size>0 and 1 or 0)+(data_file>0 and 1 or 0)+(bss>0 and 1 or 0)
  local header_size=32+nsegments*72+nsections*80+48+#dylinker+#dylib+24+24+24+24+80+16
  local text_at=align(header_size,16);local stub_size=arm and 12 or 6
  local stub_at=align(text_at+#machine,4);local text_size=align(stub_at+count*stub_size,page)
  local global_at=text_size+align(count*8,page)+align(readonly_size,page)-readonly_size
  local data_at=text_size+const_size;local link_at=data_at+align(data_file,page);local link_vm=data_at+align(writable,page)
  patch_global_addresses(base+text_at,base+global_at)
  local function patch(at,v) machine=machine:sub(1,at)..p32(v&0xffffffff)..machine:sub(at+5) end
  for _,r in ipairs(relocations) do
    local dest=stub_at+(r[2]-1)*stub_size
    if arm then
      local d=(dest-text_at-r[1])//4;assert(d>=-33554432 and d<33554432,'Mach-O BL uzaklığı aşıldı')
      patch(r[1],0x94000000|(d&0x3ffffff))
    else
      local d=dest-text_at-r[1]-4;assert(d>=-2147483648 and d<=2147483647,'Mach-O CALL uzaklığı aşıldı');patch(r[1],d)
    end
  end
  local stubs,bind,indirect={},{string.char(0x11,0x51)},{}
  for i,n in ipairs(externs) do
    local slot=text_size+(i-1)*8;local pc=stub_at+(i-1)*stub_size
    if arm then
      local d=slot//4096-pc//4096;assert(d>=-1048576 and d<1048576,'Mach-O GOT uzaklığı aşıldı')
      stubs[#stubs+1]=p32(0x90000010|((d&3)<<29)|(((d>>2)&0x7ffff)<<5),0xf9400210|(((slot%4096)//8)<<10),0xd61f0200)
    else stubs[#stubs+1]='\255\37'..p32((slot-pc-6)&0xffffffff) end

    bind[#bind+1]=string.char(0x40)..'_'..n..'\0'..string.char(0x72)..uleb((i-1)*8)..string.char(0x90)
    indirect[#indirect+1]=p32(i)
  end
  stubs=table.concat(stubs);bind=table.concat(bind)..'\0';indirect=table.concat(indirect);indirect=indirect..indirect
  local entry=text_at+labels[entries[main_entry]]
  local strings='\0_main\0';local symbols={p32(1)..string.char(0xf,1)..string.pack('<I2',0)..p64(base+entry)}
  for _,n in ipairs(externs) do
    symbols[#symbols+1]=p32(#strings)..string.char(1,0)..string.pack('<I2',0x100)..p64(0);strings=strings..'_'..n..'\0'
  end
  symbols=table.concat(symbols)
  local link='';local function append(s,a)
    link=link..zeros(align(#link,a or 1)-#link);local at=link_at+#link;link=link..s;return at
  end
  local bind_at=append(bind);local sym_at=append(symbols,8);local str_at=append(strings);local indirect_at=append(indirect,4)
  local sig_at=append('',16);local id='T.program\0';local slots=(sig_at+4095)//4096
  local sig_size=20+88+#id+slots*32;local link_size=#link+sig_size
  local function section(n,seg,at,size,alignment,flags,r1,r2)
    return name(n)..name(seg)..p64(base+at)..p64(size)..p32(at,alignment,0,0,flags or 0,r1 or 0,r2 or 0,0)
  end
  local function segment(n,at,size,prot,sections,flags,filesize,vmat)
    local zero=n=='__PAGEZERO';sections=sections or ''
    return p32(0x19,72+#sections)..name(n)..p64(zero and 0 or base+(vmat or at))..p64(zero and base or align(size,page))
      ..p64(at)..p64(zero and 0 or (filesize or size))..p32(prot,prot,#sections//80,flags or 0)..sections
  end
  local sections=section('__text','__TEXT',text_at,#machine,4,0x80000400)
  if count>0 then sections=sections..section('__stubs','__TEXT',stub_at,#stubs,2,0x80000408,0,stub_size) end
  local commands={segment('__PAGEZERO',0,0,0),segment('__TEXT',0,text_size,5,sections)}
  if const_size>0 then
    sections=count>0 and section('__got','__DATA_CONST',text_size,count*8,3,6,count) or ''
    if readonly_size>0 then sections=sections..section('__const','__DATA_CONST',global_at,readonly_size,6) end
    commands[#commands+1]=segment('__DATA_CONST',text_size,const_size,3,sections,0x10)
  end
  if writable>0 then
    local ds=data_file>0 and section('__data','__DATA',data_at,data_file,6) or ''

    if bss>0 then ds=ds..name('__bss')..name('__DATA')..p64(base+data_at+data_file)..p64(bss)..p32(0,6,0,0,1,0,0,0) end
    commands[#commands+1]=segment('__DATA',data_at,writable,3,ds,nil,align(data_file,page))
  end
  commands[#commands+1]=segment('__LINKEDIT',link_at,link_size,1,nil,nil,nil,link_vm)
  commands[#commands+1]=p32(0x80000022,48,0,0,bind_at,#bind,0,0,0,0,0,0)
  commands[#commands+1]=dylinker;commands[#commands+1]=dylib
  commands[#commands+1]=p32(0x80000028,24)..p64(entry)..p64(0)
  commands[#commands+1]=p32(0x32,24,1,0x000b0000,0,0)
  commands[#commands+1]=p32(0x1b,24)..sha256(machine..global_bytes:sub(1,Y.file_globals)):sub(1,16)
  commands[#commands+1]=p32(2,24,sym_at,count+1,str_at,#strings)
  commands[#commands+1]=p32(0xb,80,0,0,0,1,1,count,0,0,0,0,0,0,indirect_at,count*2,0,0,0,0)
  commands[#commands+1]=p32(0x1d,16,sig_at,sig_size)
  local header=p32(0xfeedfacf,arm and 0x100000c or 0x1000007,arm and 0 or 3,2,#commands,header_size-32,0x200085,0)..table.concat(commands)
  assert(#header==header_size)
  local executable=header..zeros(text_at-#header)..machine..zeros(stub_at-text_at-#machine)..stubs
  executable=executable..zeros(global_at-#executable)..global_bytes:sub(1,Y.file_globals)
  executable=executable..zeros(link_at-#executable)..link;assert(#executable==sig_at)
  local directory=be32(0xfade0c02,sig_size-20,0x20400,0x20002,88+#id,88,0,slots,sig_at)
    ..string.char(32,2,0,12)..be32(0,0,0,0)..string.pack('>I8I8I8I8',0,0,text_size,1)..id
  local hashes={};for at=1,sig_at,4096 do hashes[#hashes+1]=sha256(executable:sub(at,math.min(at+4095,sig_at))) end
  local signature=be32(0xfade0cc0,sig_size,1,0,20)..directory..table.concat(hashes);assert(#signature==sig_size)

  local temp=os.tmpname();local pending=output..'.'..temp:match('[^/\\]+$')..'.tmp';os.remove(temp)
  local out,err=io.open(pending,'wb');if not out then fail(err) end
  local ok,message=out:write(executable,signature);local closed,close_error=out:close()
  if not ok or not closed then os.remove(pending);fail(message or close_error) end
  if package.config:sub(1,1)=='/' then
    local quoted="'"..pending:gsub("'", "'\\''").."'"
    if not os.execute('/bin/chmod +x '..quoted) then os.remove(pending);fail('Mach-O çalıştırma izni ayarlanamadı') end
  end
  local renamed,reason=os.rename(pending,output);if not renamed then os.remove(pending);fail(reason) end
  print(string.format('%s: macOS Mach-O PIE %s / %s, %d bayt makine kodu (Lua bağlayıcı/imza)',output,target,instruction,#machine))
  end
  write_macho()
  return
end
local has_data=#global_bytes>0
local has_readonly=readonly_size>0;local has_writable=#global_bytes>readonly_size
local section_count=1+(has_readonly and 1 or 0)+(has_writable and 1 or 0)
local segment_size=72+section_count*80
local offset=32+segment_size+24+24
local data_vm=(#machine+63)//64*64
local data_at=(offset+#machine+63)//64*64
local payload=machine
if has_data then payload=payload..string.rep('\0',data_at-offset-#machine)..global_bytes end
local reloff=(offset+#payload+7)//8*8
local rel={}
for _,r in ipairs(relocations) do rel[#rel+1]={r[1],0x2d000000 | r[2]} end
local strings='\0_main\0'
local symbols={p32(1)..string.char(0x0f,1)..string.pack('<I2',0)..p64(labels[entries[main_entry]])}
for _,n in ipairs(externs) do
  symbols[#symbols+1]=p32(#strings)..string.char(1,0)..string.pack('<I2',0)..p64(0);strings=strings..'_'..n..'\0'
end
local global_symbols={}
for _,g in ipairs(global_order) do
  global_symbols[g.name]=#symbols
  symbols[#symbols+1]=p32(#strings)..string.char(0x0e,g.readonly and 2 or (has_readonly and 3 or 2))..string.pack('<I2',0)..p64(data_vm+g.offset)
  strings=strings..'T_global_'..g.name..'\0'
end
for _,r in ipairs(global_relocations) do
  local key=r[2].text_label
  if key and not global_symbols[key] then
    global_symbols[key]=#symbols;symbols[#symbols+1]=p32(#strings)..string.char(0x0e,1)..string.pack('<I2',0)..p64(assert(labels[key]))
    strings=strings..'T_text_'..key..'\0'
  end
  local index=global_symbols[key or r[2].name]
  if arm then rel[#rel+1]={r[1],0x3d000000|index};rel[#rel+1]={r[1]+4,0x4c000000|index}
  else rel[#rel+1]={r[1],0x1d000000|index} end
end
table.sort(rel,function(a,b) return a[1]>b[1] end)
local encoded={};for _,r in ipairs(rel) do encoded[#encoded+1]=p32(r[1],r[2]) end
local relbytes=table.concat(encoded);local symoff=reloff+#relbytes
local header=p32(0xfeedfacf,arm and 0x100000c or 0x1000007,arm and 0 or 3,1,3,segment_size+48,0,0)
local segment=p32(0x19,segment_size)..name('')..p64(0)..p64(has_data and data_vm+#global_bytes or #machine)..p64(offset)..p64(#payload)..p32(7,7,section_count,0)
local section=name('__text')..name('__TEXT')..p64(0)..p64(#machine)..p32(offset,arm and 2 or 0,reloff,#rel,0x80000400,0,0,0)
if has_readonly then section=section..name('__const')..name('__TEXT')..p64(data_vm)..p64(readonly_size)..p32(data_at,6,0,0,0,0,0,0) end
if has_writable then section=section..name('__data')..name('__DATA')..p64(data_vm+readonly_size)..p64(#global_bytes-readonly_size)..p32(data_at+readonly_size,6,0,0,0,0,0,0) end
local symtab=p32(2,24,symoff,#symbols,symoff+16*#symbols,#strings)
local platform=p32(0x32,24,1,0x000b0000,0,0)
local obj=header..segment..section..symtab..platform..payload..string.rep('\0',reloff-offset-#payload)..relbytes..table.concat(symbols)..strings
local out=assert(io.open(output,'wb'));out:write(obj);out:close()
print(string.format('%s: macOS %s / %s, %d bayt makine kodu',output,target,instruction,#machine))

end
local ok,message=pcall(main)
if not ok then io.stderr:write(tostring(message),"\n");os.exit(1) end
