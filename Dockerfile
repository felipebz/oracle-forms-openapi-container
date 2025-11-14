FROM oraclelinux:9-slim AS builder

ENV ORACLE_HOME=/opt/oracle

RUN microdnf install --nodocs -y \
        binutils gcc gcc-c++ glibc-devel libaio-devel libgcc libstdc++ libstdc++-devel libnsl sysstat \
        motif motif-devel openssl make xorg-x11-utils ksh libcap unzip \
    && microdnf clean all \
    && rm -rf /var/cache/dnf \
    && mkdir -p /opt \
    && chmod a+rx /opt \
    && useradd -b /opt -d "$ORACLE_HOME" -m -s /bin/bash oracle

COPY --chown=oracle:oracle \
    V1045121-01.zip \
    formsreports.response \
    oraInst.loc \
    /tmp/

USER oracle

WORKDIR $ORACLE_HOME

RUN unzip -q /tmp/V1045121-01.zip -d /tmp \
    && chmod +x /tmp/fmw_14.1.2.0.0_fr_linux64.bin \
    && /tmp/fmw_14.1.2.0.0_fr_linux64.bin -silent -responseFile /tmp/formsreports.response \
        -invPtrLoc /tmp/oraInst.loc -ignoreSysPrereqs -force -novalidation ORACLE_HOME=/tmp/oracle \
    && mkdir -p "$ORACLE_HOME" \
    && mv /tmp/oracle/guicommon ./ \
    && mv /tmp/oracle/nls ./ \
    && mv /tmp/oracle/lib ./ \
    && mv /tmp/oracle/oracore ./ \
    && mv /tmp/oracle/forms ./ \
    && rm -rf forms/{admin,doc,common,fads,j2ee,java,plugins,provision,templates,*.pll,*.olb}/ \
    && rm -rf guicommon/tk/ \
    && rm -rf lib/{*.a,*.jar,*.pl} \
    && rm -rf nls/lbuilder \
    && rm -rf oracore/zoneinfo/big \
    && find lib/ -name '*.so' -exec sh -c 'strip --strip-all "$@" 2>/dev/null || :' sh {} + \
    && rm -rf /tmp/{V1045121-01.zip,fmw_14.1.2.0.0_fr_linux64.bin,oracle}

FROM oraclelinux:9-slim

ENV ORACLE_HOME=/opt/oracle \
    FORMS_API_TK_BYPASS=TRUE \
    LD_LIBRARY_PATH=/opt/oracle/lib

RUN microdnf install --nodocs -y libaio motif libicu \
    && microdnf clean all \
    && rm -rf /mnt/rootfs/var/cache/dnf \
    && rm -rf /mnt/rootfs/var/lib/{rpm,dnf} \
    && mkdir -p /opt \
    && chmod a+rx /opt \
    && useradd -b /opt -d "$ORACLE_HOME" -m -s /bin/bash oracle

COPY --from=builder --chown=oracle:oracle "$ORACLE_HOME" "$ORACLE_HOME"

WORKDIR $ORACLE_HOME

USER oracle
