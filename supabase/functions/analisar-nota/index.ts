// Supabase Edge Function: analisar-nota
// Configure OPENAI_API_KEY como secret no Supabase; nunca exponha no frontend.
// Esta função recebe imagem/PDF como corpo binário. A extração OCR/PDF deve ser
// conectada ao provedor escolhido. Abaixo, a chamada multimodal de exemplo aceita imagem.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import OpenAI from "https://deno.land/x/openai@v4.69.0/mod.ts";
const cors = {
 "Access-Control-Allow-Origin": "*",
 "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
 "Access-Control-Allow-Methods": "POST, OPTIONS"
};
serve(async (req) => {
 if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
 if (req.method !== "POST") return new Response(JSON.stringify({error:"Método não permitido"}), {status:405,headers:{...cors,"Content-Type":"application/json"}});
 const apiKey = Deno.env.get("OPENAI_API_KEY");
 if (!apiKey) return new Response(JSON.stringify({error:"OPENAI_API_KEY não configurada"}), {status:500,headers:{...cors,"Content-Type":"application/json"}});
 const contentType = req.headers.get("content-type") || "";
 if (!contentType.startsWith("image/")) return new Response(JSON.stringify({error:"Nesta etapa, envie uma imagem. PDF requer etapa de extração de páginas/OCR."}), {status:415,headers:{...cors,"Content-Type":"application/json"}});
 const bytes = new Uint8Array(await req.arrayBuffer());
 if (bytes.length > 12 * 1024 * 1024) return new Response(JSON.stringify({error:"Arquivo excede 12 MB"}), {status:413,headers:{...cors,"Content-Type":"application/json"}});
 const b64 = btoa(String.fromCharCode(...bytes));
 const dataUrl = `data:${contentType};base64,${b64}`;
 const client = new OpenAI({ apiKey });
 const prompt = `Leia esta nota/cupom fiscal. Retorne SOMENTE JSON válido no formato:
 {"merchant":"","date":"YYYY-MM-DD ou null","invoice_total":0,"items":[{"description_original":"","product_name_suggestion":"","brand":null,"quantity_packages":1,"content_per_package":null,"content_unit":"un|kg|g|L|ml|unknown","unit_price":0,"line_total":0,"confidence":0.0,"needs_review":true}]}
 Não invente tamanho de embalagem, peso ou volume ausente. Diferencie número de embalagens e conteúdo por embalagem. Use needs_review=true quando houver dúvida. Valores numéricos sem símbolo monetário.`;
 try {
  const result = await client.chat.completions.create({
   model: "gpt-4o-mini",
   temperature: 0,
   response_format: { type: "json_object" },
   messages: [{role:"user",content:[{type:"text",text:prompt},{type:"image_url",image_url:{url:dataUrl,detail:"high"}}]}]
  });
  const parsed = JSON.parse(result.choices[0]?.message?.content || "{}");
  return new Response(JSON.stringify({status:"suggested",data:parsed,requires_user_review:true}), {headers:{...cors,"Content-Type":"application/json"}});
 } catch (e) {
  return new Response(JSON.stringify({error:"Falha ao analisar documento",detail:String(e)}), {status:500,headers:{...cors,"Content-Type":"application/json"}});
 }
});