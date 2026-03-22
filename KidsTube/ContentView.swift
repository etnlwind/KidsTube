//
//  ContentView.swift
//  KidsTube
//
//  Created by RYU Sangjin on 3/22/26.
//

import SwiftUI
import WebKit

// MARK: - YouTube 필터 스크립트
private let youtubeFilterScript = """
(function() {
    function hideShorts() {
        // 1. 왼쪽 사이드바 Shorts 메뉴
        document.querySelectorAll('a').forEach(function(link) {
            var href = link.getAttribute('href') || '';
            if (href === '/shorts' || href.startsWith('/shorts/') || href.includes('youtube.com/shorts')) {
                var containers = [
                    'ytd-mini-guide-entry-renderer',
                    'ytd-guide-entry-renderer',
                    'ytd-guide-section-renderer',
                    'tp-yt-paper-item'
                ];
                containers.forEach(function(selector) {
                    var el = link.closest(selector);
                    if (el) el.style.setProperty('display', 'none', 'important');
                });
            }
        });

        // 2. 사이드바 title/aria-label 기반
        ['[title="Shorts"]', '[aria-label="Shorts"]', 'ytd-mini-guide-entry-renderer'].forEach(function(sel) {
            document.querySelectorAll(sel).forEach(function(el) {
                var text = el.textContent || el.getAttribute('title') || el.getAttribute('aria-label') || '';
                if (text.trim() === 'Shorts') {
                    el.style.setProperty('display', 'none', 'important');
                }
            });
        });

        // 3. 메인 피드 Shorts 섹션 (ytd-reel-shelf-renderer: 가로 스크롤 Shorts 선반)
        document.querySelectorAll('ytd-reel-shelf-renderer').forEach(function(el) {
            el.style.setProperty('display', 'none', 'important');
        });

        // 4. ytd-rich-shelf-renderer 중 제목이 Shorts인 섹션
        document.querySelectorAll('ytd-rich-shelf-renderer').forEach(function(el) {
            var title = el.querySelector('#title, h2, span');
            if (title && title.textContent.trim().includes('Shorts')) {
                el.style.setProperty('display', 'none', 'important');
            }
        });

        // 5. Shorts 개별 동영상 카드 (피드 내 숏폼 썸네일)
        document.querySelectorAll('ytd-rich-item-renderer, ytd-video-renderer').forEach(function(el) {
            var link = el.querySelector('a[href]');
            if (link) {
                var href = link.getAttribute('href') || '';
                if (href.startsWith('/shorts/')) {
                    el.style.setProperty('display', 'none', 'important');
                }
            }
        });

        // 6. 마인크래프트 영상 최대 3개 제한 (초과 시 클릭 차단 + 팝업)
        // 이전에 차단된 오버레이 제거 후 재카운트
        document.querySelectorAll('[data-kidstube="minecraft-blocked"]').forEach(function(el) {
            el.removeAttribute('data-kidstube');
            var overlay = el.querySelector('.kidstube-mc-overlay');
            if (overlay) overlay.remove();
        });

        var minecraftCount = 0;
        document.querySelectorAll('ytd-rich-item-renderer, ytd-video-renderer, ytd-compact-video-renderer').forEach(function(el) {
            if (el.style.display === 'none') return;

            var titleEl = el.querySelector('#video-title, yt-formatted-string#video-title');
            if (!titleEl) return;

            var title = (titleEl.textContent || titleEl.getAttribute('aria-label') || '').toLowerCase();
            var minecraftKeywords = [
                'minecraft', '마인크래프트',
                '마크',      // 가장 흔한 줄임말
                '마인크',    // 마인크래프트 축약
                '마크판',    // 마크 + 판(버전/에디션)
                '마크겜',    // 마크 게임
                '마크게임',
                ' mc ',      // 영문 줄임말 (앞뒤 공백으로 오탐 방지)
                '[mc]',
                '(mc)'
            ];
            var matchedKw = minecraftKeywords.find(function(kw) { return title.includes(kw); });
            if (matchedKw) {
                minecraftCount++;
                var logStatus = minecraftCount <= 3 ? '✅ 허용 (' + minecraftCount + '/3)' : '🚫 차단 (' + minecraftCount + '/3)';
                console.log('[KidsTube] 마인크래프트 감지 | 키워드: "' + matchedKw + '" | 제목: "' + titleEl.textContent.trim() + '" | ' + logStatus);

                if (minecraftCount > 3 && !el.querySelector('.kidstube-mc-overlay')) {
                    el.setAttribute('data-kidstube', 'minecraft-blocked');
                    el.style.position = 'relative';

                    var overlay = document.createElement('div');
                    overlay.className = 'kidstube-mc-overlay';
                    overlay.style.cssText = 'position:absolute;top:0;left:0;width:100%;height:100%;z-index:9999;cursor:not-allowed;';
                    overlay.addEventListener('click', function(e) {
                        e.preventDefault();
                        e.stopPropagation();
                        console.log('[KidsTube] 차단된 영상 클릭 시도: "' + titleEl.textContent.trim() + '"');
                        showMinecraftLimitPopup();
                    }, true);
                    el.appendChild(overlay);
                }
            }
        });
    }

    function showMinecraftLimitPopup() {
        if (document.getElementById('kidstube-popup')) return;

        var backdrop = document.createElement('div');
        backdrop.id = 'kidstube-backdrop';
        backdrop.style.cssText = 'position:fixed;top:0;left:0;width:100%;height:100%;background:rgba(0,0,0,0.6);z-index:99998;';

        var popup = document.createElement('div');
        popup.id = 'kidstube-popup';
        popup.style.cssText = [
            'position:fixed',
            'top:50%',
            'left:50%',
            'transform:translate(-50%,-50%)',
            'background:#1a1a2e',
            'border:2px solid #4a9eff',
            'border-radius:20px',
            'padding:40px 48px',
            'z-index:99999',
            'text-align:center',
            'box-shadow:0 0 40px rgba(74,158,255,0.4)',
            'max-width:420px',
            'width:90%',
            'font-family:-apple-system,BlinkMacSystemFont,sans-serif'
        ].join(';');

        popup.innerHTML = [
            '<div style="font-size:56px;margin-bottom:16px">🎮</div>',
            '<h2 style="color:#fff;margin:0 0 14px;font-size:22px;font-weight:700">오늘의 마인크래프트 완료!</h2>',
            '<p style="color:#aac4ff;margin:0 0 28px;line-height:1.7;font-size:15px">',
            '오늘 볼 수 있는 3개의 마인크래프트 영상을<br>다 보셨어요. 내일 다시 보세요. 😉',
            '</p>',
            '<button id="kidstube-close-btn" style="',
            'background:linear-gradient(135deg,#4a9eff,#0070f3);',
            'color:#fff;border:none;border-radius:12px;',
            'padding:14px 40px;font-size:16px;font-weight:700;',
            'cursor:pointer;letter-spacing:0.5px;',
            '">확인</button>'
        ].join('');

        function closePopup() {
            popup.remove();
            backdrop.remove();
        }

        document.body.appendChild(backdrop);
        document.body.appendChild(popup);
        document.getElementById('kidstube-close-btn').addEventListener('click', closePopup);
        backdrop.addEventListener('click', closePopup);
    }

    // 즉시 실행
    hideShorts();

    // MutationObserver: DOM 변경 감지
    var observer = new MutationObserver(hideShorts);
    observer.observe(document.documentElement, { childList: true, subtree: true });

    // 주기적 재실행 (SPA 페이지 전환 대응)
    setInterval(hideShorts, 800);
})();
"""

// MARK: - WebView 공통 설정
private func makeWebViewConfig() -> WKWebViewConfiguration {
    let config = WKWebViewConfiguration()
    let userContent = WKUserContentController()
    let script = WKUserScript(
        source: youtubeFilterScript,
        injectionTime: .atDocumentEnd,
        forMainFrameOnly: false
    )
    userContent.addUserScript(script)
    config.userContentController = userContent
    return config
}

// MARK: - WebView (macOS)
#if os(macOS)
struct WebView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> WKWebView {
        let config = makeWebViewConfig()
        config.applicationNameForUserAgent = "Version/17.0 Safari/605.1.15"

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.customUserAgent =
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}
}

// MARK: - WebView (iOS / iPadOS)
#else
struct WebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let config = makeWebViewConfig()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
#endif

// MARK: - ContentView
struct ContentView: View {
    var body: some View {
        WebView(url: URL(string: "https://www.youtube.com")!)
            .ignoresSafeArea()
    }
}

#Preview {
    ContentView()
}
