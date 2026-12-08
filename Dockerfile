###############################################################################
#
# Licensed to the Apache Software Foundation (ASF) under one
# or more contributor license agreements.  See the NOTICE file
# distributed with this work for additional information
# regarding copyright ownership.  The ASF licenses this file
# to you under the Apache License, Version 2.0 (the
# "License"); you may not use this file except in compliance
# with the License.  You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing,
# software distributed under the License is distributed on an
# "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
# KIND, either express or implied.  See the License for the
# specific language governing permissions and limitations
# under the License.
#
###############################################################################
FROM python:3.12-slim AS build

RUN apt-get update -y && \
    apt-get install -y --no-install-recommends wget git ca-certificates binutils && \
    rm -rf /var/lib/apt/lists/*

# install csv2bufr, without pip in the virtual environment, strip debug
# symbols from the bundled libraries and put the ecCodes tools on the path
COPY . /tmp/csv2bufr
RUN python3 -m venv --without-pip /venv && \
    pip3 --python /venv/bin/python install --no-cache-dir /tmp/csv2bufr && \
    find /venv/lib -name "*.so*" -type f -exec strip --strip-unneeded {} + && \
    ln -s /venv/lib/python3*/site-packages/eccodeslib/bin/* /venv/bin/

# get latest version of csv2bufr templates
RUN export c2bt=`git -c 'versionsort.suffix=-' ls-remote --tags --sort='v:refname' https://github.com/World-Meteorological-Organization/csv2bufr-templates.git | tail -1 | cut -d '/' -f 3|sed 's/v//'` && \
    mkdir /opt/csv2bufr &&  \
    cd /opt/csv2bufr && \
    wget https://github.com/World-Meteorological-Organization/csv2bufr-templates/archive/refs/tags/v${c2bt}.tar.gz && \
    tar -zxf v${c2bt}.tar.gz --strip-components=1 csv2bufr-templates-${c2bt}/templates && \
    rm v${c2bt}.tar.gz

# final image
FROM python:3.12-slim

RUN apt-get update -y && \
    apt-get upgrade -y && \
    rm -rf /var/lib/apt/lists/*

COPY --from=build /venv /venv
COPY --from=build /opt/csv2bufr /opt/csv2bufr
ENV PATH=/venv/bin:$PATH
