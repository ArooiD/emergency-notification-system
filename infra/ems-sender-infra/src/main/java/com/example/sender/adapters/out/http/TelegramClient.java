package com.example.sender.adapters.out.http;

import com.example.sender.service.telegram.TelegramResponse;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.service.annotation.HttpExchange;

@HttpExchange(url = "https://api.telegram.org/")
public interface TelegramClient {

    @GetMapping(value = "/bot{token}/sendMessage?chat_id={chatId}&text={content}")
    TelegramResponse sendMessage(@PathVariable String chatId, @PathVariable String content, @PathVariable String token);
}
