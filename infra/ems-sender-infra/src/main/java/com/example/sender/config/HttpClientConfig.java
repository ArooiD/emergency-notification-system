package com.example.sender.config;

import org.springframework.beans.factory.config.BeanPostProcessor;
import org.springframework.beans.factory.support.DefaultListableBeanFactory;
import org.springframework.context.ApplicationContext;
import org.springframework.context.ApplicationContextAware;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.service.annotation.HttpExchange;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;

@Configuration
public class HttpClientConfig implements BeanPostProcessor, ApplicationContextAware {

    private ApplicationContext context;
    private HttpServiceProxyFactory factory;

    @Override
    public void setApplicationContext(ApplicationContext context) {
        this.context = context;
        this.factory = HttpServiceProxyFactory.builder().build();
    }

    @Override
    public Object postProcessAfterInitialization(Object bean, String beanName) {
        if (bean instanceof Class<?> clazz && clazz.isInterface()) {
            if (clazz.isAnnotationPresent(HttpExchange.class)) {
                var proxy = factory.createClient(clazz);
                var beanFactory = (DefaultListableBeanFactory) context.getAutowireCapableBeanFactory();
                beanFactory.registerSingleton(clazz.getSimpleName(), proxy);
                return proxy;
            }
        }
        return bean;
    }
}
