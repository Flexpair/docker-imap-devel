FROM ubuntu:16.04

LABEL org.opencontainers.image.authors="antespi@gmail.com"

ENV MAILNAME=localdomain.test \
    MAIL_ADDRESS= \
    MAIL_PASS= \
    MAIL_FS_USER=docker \
    MAIL_FS_HOME=/home/docker

RUN set -x; \
    apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y \
    && echo "postfix postfix/mailname string $MAILNAME" | debconf-set-selections \
    && echo "postfix postfix/main_mailer_type string 'Internet Site'" | debconf-set-selections \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        dovecot-core \
        dovecot-imapd \
        dovecot-lmtpd \
        gosu \
        iproute2 \
        postfix \
        rsyslog \
        sudo \
    && apt-get clean -y && apt-get autoclean -y && apt-get autoremove -y \
    && rm -rf /var/cache/apt/archives/* /var/cache/apt/*.bin /var/lib/apt/lists/* \
    && rm -rf /usr/share/man/* && rm -rf /usr/share/doc/* \
    && touch /var/log/auth.log \
    # Create mail user \
    && adduser "$MAIL_FS_USER" --home "$MAIL_FS_HOME" --shell /bin/false --disabled-password --gecos "" \
    && chown -R "${MAIL_FS_USER}:" "$MAIL_FS_HOME" \
    && usermod -aG "$MAIL_FS_USER" postfix \
    && usermod -aG "$MAIL_FS_USER" dovecot \
    && usermod -aG adm "$MAIL_FS_USER" \
    && echo "Installed: OK"

COPY postfix /etc/postfix

COPY dovecot/auth-passwdfile.inc /etc/dovecot/conf.d/
COPY dovecot/??-*.conf /etc/dovecot/conf.d/

COPY entrypoint /usr/local/bin/
RUN chmod a+rx /usr/local/bin/entrypoint \
    && printf '%s\n' \
        'Defaults:docker env_keep += "MAILNAME MAIL_ADDRESS MAIL_PASS MAIL_FS_USER MAIL_FS_HOME"' \
        'docker ALL=(root) NOPASSWD: /usr/local/bin/entrypoint' \
        > /etc/sudoers.d/mail-entrypoint \
    && chmod 0440 /etc/sudoers.d/mail-entrypoint \
    && visudo -cf /etc/sudoers.d/mail-entrypoint

VOLUME ["/var/mail"]
EXPOSE 25 143 993

ENTRYPOINT ["sudo", "-n", "/usr/local/bin/entrypoint"]

USER docker
CMD ["tail", "-fn", "0", "/var/log/mail.log"]
