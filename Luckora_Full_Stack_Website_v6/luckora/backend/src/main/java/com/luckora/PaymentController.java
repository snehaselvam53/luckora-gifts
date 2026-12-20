package com.luckora;

import com.razorpay.Order;
import com.razorpay.RazorpayClient;
import com.razorpay.Utils;
import org.json.JSONObject;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.*;
import org.springframework.web.bind.annotation.*;
import java.util.Map;

@RestController
@RequestMapping("/api/payments")
@CrossOrigin(origins = "${frontend.url}")
public class PaymentController {
 @Value("${razorpay.key-id}") private String keyId;
 @Value("${razorpay.key-secret}") private String keySecret;

 @PostMapping("/create-order")
 public ResponseEntity<?> createOrder(@RequestBody Map<String,Object> body) {
  try {
   if(keyId.isBlank() || keySecret.isBlank()) return ResponseEntity.status(503).body(Map.of("error","Razorpay keys are not configured."));
   int amount = Integer.parseInt(String.valueOf(body.getOrDefault("amount","0")));
   if(amount < 100) return ResponseEntity.badRequest().body(Map.of("error","Invalid amount."));
   RazorpayClient client = new RazorpayClient(keyId,keySecret);
   JSONObject request = new JSONObject();
   request.put("amount", amount * 100);
   request.put("currency","INR");
   request.put("receipt","luckora_"+System.currentTimeMillis());
   Order order = client.orders.create(request);
   return ResponseEntity.ok(Map.of("orderId",order.get("id"),"amount",order.get("amount"),"currency",order.get("currency"),"keyId",keyId));
  } catch(Exception ex) {
   return ResponseEntity.status(500).body(Map.of("error","Unable to create payment order."));
  }
 }

 @PostMapping("/verify")
 public ResponseEntity<?> verify(@RequestBody Map<String,String> body) {
  try {
   String payload = body.get("razorpay_order_id")+"|"+body.get("razorpay_payment_id");
   boolean valid = Utils.verifySignature(payload,body.get("razorpay_signature"),keySecret);
   if(!valid) return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("verified",false));
   return ResponseEntity.ok(Map.of("verified",true,"paymentId",body.get("razorpay_payment_id")));
  } catch(Exception ex) {
   return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("verified",false));
  }
 }
}