package quanlychitieu.controller;



import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestTemplate;

@Component
public class KeepAlive {

    private final RestTemplate restTemplate = new RestTemplate();

    @Value("${RENDER_EXTERNAL_URL:}")
    private String appUrl;

    @Scheduled(fixedRate = 600000)
    public void keepAlive() {
        if (appUrl != null && !appUrl.isEmpty()) {
            try {
                restTemplate.getForObject(appUrl + "/ping", String.class);
            } catch (Exception ignored) {
            }
        }
    }
}