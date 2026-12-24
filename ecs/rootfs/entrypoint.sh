#!/bin/sh
#
# initial configuration for ejabberd before starting ejabberd server
#
set -x

function register_jitsi_users {
    # Keep the passwords below out of the container log.
    set +x

    echo "Wait for ejabberd to be ready..."
    # BusyBox nc: "localhost" may resolve to ::1 and fail if ejabberd is IPv4-only
    while ! nc -z 127.0.0.1 5222; do
        sleep 1
    done

    # wait for ejabberd to fully start
    sleep 2

    cd /home/ejabberd/bin
    ./ejabberdctl unregister jvb auth.$XMPP_DOMAIN
    ./ejabberdctl register jvb auth.$XMPP_DOMAIN $JVB_AUTH_PASSWORD
    ./ejabberdctl unregister jibri auth.$XMPP_DOMAIN
    ./ejabberdctl register jibri auth.$XMPP_DOMAIN $JIBRI_XMPP_PASSWORD
    ./ejabberdctl unregister focus auth.$XMPP_DOMAIN
    ./ejabberdctl register focus auth.$XMPP_DOMAIN $JICOFO_AUTH_PASSWORD
    ./ejabberdctl unregister recorder recorder.$XMPP_DOMAIN
    ./ejabberdctl register recorder recorder.$XMPP_DOMAIN $JIBRI_RECORDER_PASSWORD
    ./ejabberdctl unregister jigasi auth.$XMPP_DOMAIN
    ./ejabberdctl register jigasi auth.$XMPP_DOMAIN $JIGASI_XMPP_PASSWORD

    if [ -n "$AI_AGENT_XMPP_PASSWORD" ]; then
        # The AI assistant, and its listener hidden on the recorder domain.
        ./ejabberdctl unregister agent ai.$XMPP_DOMAIN
        ./ejabberdctl register agent ai.$XMPP_DOMAIN "$AI_AGENT_XMPP_PASSWORD"
        ./ejabberdctl unregister ailistener recorder.$XMPP_DOMAIN
        ./ejabberdctl register ailistener recorder.$XMPP_DOMAIN "$AI_AGENT_XMPP_PASSWORD"
    fi

    if [ -n "$JIGASI_TRANSCRIBER_PASSWORD" ]; then
        ./ejabberdctl unregister transcriber recorder.$XMPP_DOMAIN
        ./ejabberdctl register transcriber recorder.$XMPP_DOMAIN "$JIGASI_TRANSCRIBER_PASSWORD"
    fi
}


export JWT_SECRET=$(echo -n "$JWT_APP_SECRET" | base64 | tr -d '\n')
export XMPP_MUC_DOMAIN_PREFIX=$(echo -n "$XMPP_MUC_DOMAIN" | sed 's/\..*//')

tpl /default/ejabberd.yml > /home/ejabberd/conf/ejabberd.yml

# for debugging
# cat /home/ejabberd/conf/ejabberd.yml

# need to run at background for ejabberd to start to run
register_jitsi_users &

# start ejabberd entrypoint
/sbin/tini -s /home/ejabberd/bin/ejabberdctl foreground "$@"
