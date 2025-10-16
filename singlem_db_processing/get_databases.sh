BASE=/srv/db/singlem_packages/S3.1.0.metapackage_20221209.smpkg.zb/payload_directory
OUT="/srv/db/singlem_packages/S3.1.0.metapackage_20221209_diamond_databases"

BASE=/srv/db/singlem_packages/S3.2.0.GTDB_r214.metapackage_20230428.smpkg.zb/payload_directory
OUT=/srv/db/singlem_packages/S3.2.0.GTDB_r214.metapackage_20230428_diamond_databases

BASE=/srv/db/singlem_packages/S3.2.1.GTDB_r214.metapackage_20231006.smpkg.zb/payload_directory
OUT=/srv/db/singlem_packages//S3.2.1.GTDB_r214.metapackage_20231006_diamond_databases

BASE=/srv/db/singlem_packages/S4.3.0.GTDB_r220.metapackage_20240523.smpkg.zb/payload_directory
OUT=/srv/db/singlem_packages/S4.3.0.GTDB_r220.metapackage_20240523.smpkg.zb_diamond_databases

BASE=/srv/db/singlem_packages/S5.4.0.GTDB_r226.metapackage_20250331.smpkg.zb/payload_directory
OUT=/srv/db/singlem_packages/S5.4.0.GTDB_r226.metapackage_20250331.smpkg.zb_diamond_databases

mkdir -p $OUT
for i in `ls -d $BASE/*.spkg`; do

package_name=$(basename $i .spkg)

ln -s $i/$package_name/S3.dmnd $OUT/${package_name}.dmnd

done

exit 1
BASE="/srv/db/singlem_packages/S3.metapackage_20220906.smpkg"
OUT="/srv/db/singlem_packages/S3.metapackage_20220906_diamond_databases"

mkdir -p $OUT
#/srv/db/singlem_packages/S3.metapackage_20220906.smpkg/S3.26.ribosomal_L19e.spkg/S3.26.ribosomal_L19e/S3.dmnd
for i in `ls -d $BASE/*.spkg`; do

package_name=$(basename $i .spkg)

ln -s $i/$package_name/S3.dmnd $OUT/${package_name}.dmnd

done
