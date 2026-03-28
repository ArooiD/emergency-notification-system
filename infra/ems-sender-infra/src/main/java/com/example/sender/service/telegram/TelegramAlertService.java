package com.example.sender.service.telegram;

import com.example.sender.adapters.out.http.TelegramClient;
import com.example.sender.adapters.dto.response.TemplateHistoryResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.util.Optional;

@Slf4j
@Service
@RequiredArgsConstructor
public class TelegramAlertService {

    @Value("${notification.services.telegram.token}")
    private String token;

    private final TelegramClient telegramApiClient;

    public boolean sendMessage(String telegramId, TemplateHistoryResponse template) {
        String imageUrl = Optional.ofNullable(template.imageUrl()).orElse("");
        String content = Optional.ofNullable(template.content()).orElse("");
        String message = """
                %s
                                
                %s
                                
                %s
                """.formatted(template.title(), content, imageUrl);

        return send(telegramId, message);
    }

    private boolean send(String telegramId, String message) {
        try {
            TelegramResponse telegramResponse = telegramApiClient.sendMessage(telegramId, message, token);
            return telegramResponse.ok();
        } catch (Exception e) {
            return false; // TODO: 2 ways: user not found / user blocked bot
        }
    }
}
